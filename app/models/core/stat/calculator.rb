# MudClub - The open source Rails platform to manage amateur sports clubs.
# Copyright (C) 2026  Iván González Angullo
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the Affero GNU General Public License as published
# by the Free Software Foundation, either version 3 of the License, or any
# later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.
#
# contact email - iangullo@gmail.com.

# app/models/core/stat/calculator.rb
# ================================================
# Generic, catalog-driven derivation of stats.
#
# Reads the sport's +statistics+ catalog and +scoring+ settings; there is
# no per-sport logic in this class. Derivation has two entry points:
#
#   * +parse(event, stats_data)+       — from submitted form params
#   * +recompute(event_id, aid, stats)+ — from persisted stats (writes back)
# ================================================
class Stat
	class Calculator
		SOURCE_KIND_FOR      = { score: :made, attempt: :attempt }.freeze
		SCORING_SOURCE_KINDS = %i[made attempt].freeze
		MAX_FOLD_ITERATIONS  = 10

		def initialize(sport)
			@sport      = sport
			@statistics = sport.statistics
			@scoring    = sport.scoring || {}
			index!
		end

		# Augments +stats_data+ in place with derived values for every athlete
		# in the event. Returns +stats_data+ for chaining into Stat::Writer.
		def parse(event, stats_data)
			event.athletes.each do |athlete|
				prefix    = "#{athlete.id}_0_"
				submitted = extract_from_params(stats_data, prefix)
				next if submitted.empty?

				derived = derive(submitted)
				write_derived_to_params(stats_data, prefix, derived)
			end
			stats_data
		end

		# Recomputes derived values from persisted stats and writes them back.
		# Mutates +stats+ (the array) so newly-created records are visible to
		# callers holding the same array — mirrors the old behaviour of
		# compute_shooting_totals.
		def recompute(event_id, athlete_id, stats)
			submitted = extract_from_stats(stats)
			derived   = derive(submitted)
			persist_derived(event_id, athlete_id, derived, stats)
		end

		private
			def index!
				@components = @statistics.each_with_object({}) do |entry, hash|
					comps = Array(entry[:components])
					hash[entry.key] = comps if comps.any?
				end

				@scoring_sources = @statistics.select do |entry|
					entry[:points] &&
						SCORING_SOURCE_KINDS.include?(entry[:kind]) &&
						!component_of_scoring?(entry)
				end

				@scoring_totals = @statistics.select do |entry|
					entry[:family] == :scoring &&
						entry[:editable] == false &&
						%i[score attempt].include?(entry[:kind])
				end
			end

			def component_of_scoring?(entry)
				@statistics.any? do |other|
					other[:points] && Array(other[:components]).include?(entry.key)
				end
			end

			# ── Extraction ─────────────────────────────────────────
			def extract_from_params(stats_data, prefix)
				stats_data.each_with_object({}) do |(key, raw), hash|
					next unless key.to_s.start_with?(prefix)

					concept_id = key.to_s.delete_prefix(prefix).to_i
					entry      = @statistics.entry(concept_id)
					next unless entry

					hash[entry.key] = raw.to_i
				end
			end

			def extract_from_stats(stats)
				stats.each_with_object({}) do |stat, hash|
					entry = @statistics.entry(stat.concept)
					next unless entry

					hash[entry.key] = stat.value.to_i
				end
			end

			# ── Derivation ─────────────────────────────────────────
			def derive(submitted)
				values = submitted.dup
				fold_components(values)
				compute_scoring_totals(values)
				values
			end

			# Fold components until stable. Only fires on a parent whose at least
			# one child is already known (submitted or previously derived). This
			# preserves the original rule: submitting a higher-level value (e.g.
			# t2m from the match form) does not get overwritten by an empty fold.
			def fold_components(values)
				known      = values.keys.to_set
				iterations = 0
				loop do
					changed = false

					@components.each do |parent, children|
						next unless children.any? { |c| known.include?(c) }

						new_value = children.sum { |c| values[c].to_i }
						if values[parent] != new_value
							values[parent] = new_value
							changed        = true
						end
						known << parent
					end

					break unless changed
					break if (iterations += 1) >= MAX_FOLD_ITERATIONS
				end
			end

			# Sum scoring sources into their totals. The mapping from a scoring
			# total's kind to its source kind is in SOURCE_KIND_FOR, with a
			# per-entry override via entry[:sources_kind] for non-conforming sports.
			def compute_scoring_totals(values)
				@scoring_totals.each do |entry|
					sources_kind = sources_kind_for(entry)
					next unless sources_kind

					total = @scoring_sources
										.select { |s| s[:kind] == sources_kind }
										.sum { |s| values[s.key].to_i * s[:points].to_i }

					values[entry.key] = total
				end
			end

			def sources_kind_for(entry)
				entry[:sources_kind] || SOURCE_KIND_FOR[entry[:kind]]
			end

			# ── Persistence ────────────────────────────────────────
			def write_derived_to_params(stats_data, prefix, derived)
				derived.each do |key, value|
					concept_id = @statistics.enum[key]
					next unless concept_id

					stats_data["#{prefix}#{concept_id}"] = value
				end
			end

			def persist_derived(event_id, athlete_id, derived, stats)
				computable_keys.each do |key|
					concept_id = @statistics.enum[key]
					next unless concept_id
					next unless derived.key?(key)

					persist_stat(event_id, athlete_id, concept_id, derived[key], stats)
				end
			end

			# Only +editable: false+ entries are recomputed from the DB path —
			# the ones a user cannot have set directly (pts, pta, fgm, fga, trb).
			# +editable: true+ derived entries (t2m, t2a) are folded from their
			# components at write time; recompute must not overwrite them.
			def computable_keys
				(@components.keys + @scoring_totals.map(&:key)).select do |key|
					@statistics.fetch(key)[:editable] == false
				end
			end

			def persist_stat(event_id, athlete_id, concept_id, value, stats)
				existing = stats.find do |s|
					s.concept == concept_id &&
						s.period == 0 &&
						s.kind.to_s == "athlete"
				end

				if existing
					existing.update!(value: value) if existing.value != value
				else
					stats << Stat.create!(
						Stat.build_attrs(
							event_id:, period: 0, concept: concept_id,
							kind: :athlete, athlete_id:, value:
						)
					)
				end
			end
	end
end
