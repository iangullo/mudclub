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

# app/controllers/calendar/slots_controller.rb
# ================================================
# Management of training slots for clubs - timetables
# ================================================
class Calendar::SlotsController < ApplicationController
	before_action :set_slot, only: [ :show, :edit, :update, :destroy ]


	# GET /clubs/x/slots or /clubs/x/slots.json
	def index
		@policy = check_policy!(Calendar::SlotPolicy, club: @club)

		@locations = Location.search(club_id: @club&.id).practice.order(name: :asc)
		@location  = Location.find_by_id(params[:location_id]) || @locations.first
		title      = helpers.slot_header(title: Calendar::Slot.label(:plural))
		title     << helpers.slot_search_bar(true)
		@title    = create_fields(title)
		week_view if @location
		@btn_add   = create_button({ kind: :add, url: new_path_for(@club, :slot, location_id: @location&.id, season_id: @season.id), frame: :modal }) if @policy.new?
		@submit    = create_submit(close: :back, submit: nil, retlnk: path_for(@club))
	end

	# GET /clubs/x/slots/1 or /clubs/x/slots/1.json
	def show
		@policy = check_policy!(Calendar::SlotPolicy, club: @club, record: @slot)

		@title   = create_fields(helpers.slot_header(title: @slot.team.to_s, subtitle: @slot.team.season.name))
		@fields  = create_fields(helpers.slot_show)
		@submit  = create_submit(submit: u_manager? ? edit_path_for(@slot) : nil, frame: u_manager? ? :modal : nil)
	end

	# GET /clubs/x/slots/new
	def new
		@policy = check_policy!(Calendar::SlotPolicy, club: @club)

		set_location
		@slot = Calendar::Slot.new(
			season_id:   @season.id,
			location_id: @location.id,
			wday:        1,
			start:       Time.new(2021, 8, 30, 17, 00),
			duration:    90,
			team_id:      0
		)
		prepare_form(:new)
	end

	# GET /clubs/x/slots/1/edit
	def edit
		@policy = check_policy!(Calendar::SlotPolicy, club: @club, record: @slot)

		prepare_form(:edit)
	end

	# POST /clubs/x/slots or /clubs/x/slots.json
	def create
		@policy = check_policy!(Calendar::SlotPolicy, club: @club)

		@slot = Calendar::Slot.new(start: Time.new(2021, 8, 30, 17, 00)) unless @slot
		respond_to do |format|
			@slot.rebuild(slot_params) # rebuild @slot
			if @slot.changed?
				if @slot.save # try to store
					a_desc = "#{Calendar::Slot.msg(:created)} '#{@slot}'"
					register_action(:created, a_desc, url: path_for(@slot), modal: true)
					format.html { redirect_to crud_return, notice: helpers.flash_message(a_desc, "success"), data: { turbo_action: "replace" } }
					format.json { render :index, status: :created, location: @slot }
				else
					prepare_form("new")
					format.html { render :new, status: :unprocessable_entity }
					format.json { render json: @slot.errors, status: :unprocessable_entity }
				end
			else
				format.html { redirect_to index_path_for(@slot), notice: no_data_notice, data: { turbo_action: "replace" } }
				format.json { render :index, status: :unprocessable_entity, location: index_path_for(@slot) }
			end
		end
	end

	# PATCH/PUT /clubs/x/slots/1 or /clubs/x/slots/1.json
	def update
		@policy = check_policy!(Calendar::SlotPolicy, club: @club, record: @slot)

		respond_to do |format|
			@slot.rebuild(slot_params) # rebuild @slot
			retlnk = crud_return
			if @slot.changed?
				if @slot.save
					a_desc = "#{Calendar::Slot.msg(:updated)} '#{@slot}'"
					register_action(:updated, a_desc, url: path_for(@slot, rdx: 2), modal: true)
					format.html { redirect_to retlnk, notice: helpers.flash_message(a_desc, "success"), data: { turbo_action: "replace" } }
					format.json { render :index, status: :ok, location: @slot }
				else
					prepare_form(:edit)
					format.html { render :edit, status: :unprocessable_entity }
					format.json { render json: @slot.errors, status: :unprocessable_entity }
				end
			else
				format.html { redirect_to retlnk, notice: no_data_notice, data: { turbo_action: "replace" } }
				format.json { render :index, status: :ok, location: retlnk }
			end
		end
	end

	# DELETE /clubs/x/slots/1 or /clubs/x/slots/1.json
	def destroy
		@policy = check_policy!(Calendar::SlotPolicy, club: @club, record: @slot)

		s_name = @slot.to_s
		retlnk = crud_return
		@slot.destroy
		respond_to do |format|
			a_desc = "#{Calendar::Slot.msg(:deleted)} '#{s_name}'"
			register_action(:deleted, a_desc)
			format.html { redirect_to retlnk, status: :see_other, notice: helpers.flash_message(a_desc), data: { turbo_action: "replace" } }
			format.json { head :no_content }
		end
	end

	private
		# wrapper to set return link for CRUD operations
		def crud_return
			index_path_for(@slot, season_id: @season&.id, location_id: @slot.location_id)
		end

		# Create fresh time_table slices for each timetable row
		def create_slices
			slices  = []
			t_start = Time.utc(2000, 1, 1, 16, 00)
			t_end   = Time.utc(2000, 1, 1, 22, 30)
			t_hour  = t_start # reset clock
			while t_hour < t_end  # cicle the full day
				slices << { time: t_hour, label: t_hour.min==0 ? (t_hour.hour.to_s.rjust(2, "0") + ":00") : nil, chunks: [] }
				t_hour = t_hour + 15.minutes  # 15 min intervals
			end
			slices
		end

		# Create associated gap if needed
		# if t_slot is passed, it needs to be operationg at s_time
		def create_gap(s_time, d_cols, s_slots, t_slot = nil, t_cols = 0)
			gap = nil  # no gap yet
			if t_cols < d_cols # only create if we have a wider d_col
				t_slots = t_slot ? s_slots.excluding(t_slot) : s_slots
				overlap = t_slot ? t_slots.size>0 : false # check overlaps
				gap = { gap: true, rows: 1, cols: d_cols-t_cols } unless overlap  # we will need a gap
			end
			gap
		end

		# CALCULATE HOW MANY cols we need to reserve for this day
		# i.e. overlapping teams in same location/time
		def day_cols(sea_id, loc_id, wday)
			res     = 1
			s_time  = Time.new(2021, 9, 1, 16, 0)
			e_time  = Time.new(2021, 9, 1, 22, 30)
			t_time  = s_time
			d_slots = Calendar::Slot.by_wday(wday, @w_slots)
			while t_time < e_time do	# check the full day
				s_count = 0
				d_slots.each { |slot|
					s_count = s_count+1 if slot.at_work?(wday, t_time)
				}
				res     = s_count if s_count > res
				t_time  = t_time + 15.minutes
			end
			res
		end

		# prepare fields to render edit/new slot form
		def prepare_form(action)
			@fields = create_fields(helpers.slot_form(title: Calendar::Slot.act(action)))
			@submit = create_submit
		end

		# prepare valid locations for the slots view
		def set_location
			@locations = Location.search(club_id: @club&.id).practice.order(name: :asc)
			loc_id     = get_param(:location_id, objid: true)|| @slot&.location_id || @locations.first.id
			@location  = @slot&.location || Location.find_by_id(loc_id)
		end

		# Use callbacks to share common setup or constraints between actions.
		# create the timetable view table
		# requires that @location & @season defined
		def week_view
			@w_slots = Calendar::Slot.search({ season_id: @season.id, location_id: @location.id })
			@slices  = create_slices # each slice is a hash {time:, label:, chunks:} Chunks are <td>
			@d_cols  = [ 1 ]  # day columns
			1.upto(5) { |i|
				@d_cols << { name: Calendar::I18n.val(:daynames_short)[i], cols: day_cols(@season.id, @location.id, i) }
				d_slots = Calendar::Slot.by_wday(i, @w_slots) # check only daily slots
				@slices.each { |slice| # create slice chunks for this day
					gap     = nil
					s_slots = Calendar::Slot.at_time(slice[:time], d_slots) # slots working on this slice
					unless s_slots.empty?
						s_slots.each { |t_slot| # slots working on this slice
							t_cols = t_slot.timecols(@d_cols[i][:cols], w_slots: d_slots)
							t_rows = t_slot.timerows(i, slice[:time])
							if t_slot.start==slice[:time] # slot starts in this slice
								slice[:chunks] << { slot: t_slot, rows: t_rows, cols: t_cols }
								gap = create_gap(slice[:time], @d_cols[i][:cols], s_slots, t_slot, t_cols)
							elsif t_slot.at_work?(i, slice[:time]) # slot running on this space
								gap = create_gap(slice[:time], @d_cols[i][:cols], s_slots, t_slot, t_cols)
							end
						}
					else
						gap = { rows: 1, cols: @d_cols[i][:cols] }
					end
					slice[:chunks] << gap if gap  # insert gap if required
				}
			}
		end

		def set_slot
			@slot   = Calendar::Slot.find_by_id(params[:id].presence) unless @slot&.id == params[:id].presence.to_i
			@club   = @slot&.team&.club
			@season = @slot&.team&.season
			set_location
		end

		# Only allow a list of trusted parameters through.
		def slot_params
			params.require(:slot).permit(
				:id, :club_id, :duration, :hour, :location_id,
				:min, :rdx, :season_id, :start, :team_id, :wday
			)
		end
end
