# MudClub - Modular Rails application for managing sports clubs.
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
#
# For details on the DSL available within this file, see https://guides.rubyonrails.org/routing.html
Rails.application.routes.draw do
	#-------------------------------------
	# Core service routes
	#-------------------------------------
	root to: "home#index"
	get "home/index"
	get "/my-registrations", to: "home#my_registrations", as: :my_registrations

	#---------------------------------------------------------
	# Server-related (i.e. not Club or User-specific )
	#---------------------------------------------------------
	resource :server, controller: :server, only: [ :show, :edit, :update ] do
		get :about
		get :log
		delete :clear_log
	end

	resources :seasons

	resources :sports do
		get :rules, on: :member
		resources :categories
		resources :divisions
	end

	concern :documentable do
		resources :documents do
			member do
				patch :submit_for_verification
				patch :verify
				patch :reject
				patch :activate
				patch :archive
				get   :versions
			end
		end
	end

	#-------------------------------------
	# User pages
	#-------------------------------------
	devise_for :users, skip: [ :registrations ]

	as :user do
		get "users/edit" => "devise/registrations#edit", :as => "edit_user_registration"
		put "users" => "devise/registrations#update", :as => "user_registration"
	end

	resources :users do
		member do
			get    :actions
			delete :clear_actions
			patch  :anonymize
		end
		concerns :documentable
	end

	#-------------------------------------
	# Clubs are the main organizational units
	#-------------------------------------
	resources :clubs do
		# Club-scoped activity log (Club Managers & System Admins)
		member do
			get    :log
			delete :clear_log
		end

		# Facilities available to the club
		resources :locations

		# Club documentation
		concerns :documentable

		# Club participation
		resources :registrations, only: %i[index show new create] do
			member do
				patch :send_for_review
				get   :review
				patch :request_information
				patch :approve
				get   :reject_form
				patch :reject
				patch :cancel
			end
			concerns :documentable
		end

		resources :members, controller: :memberships, except: :destroy do
			resources :assignments, only: %i[show edit update]
			member do
				patch :terminate
				patch :anonymize # Maps directly to the compliance pipeline
			end
		end

		resources :assignments, only: %i[index show edit update new create]

		# Calendar objects
		scope module: :calendar do
			resources :events
			resources :slots
		end

		# Club teams
		resources :teams do
			resources :assignments, only: %i[show new edit create update]
			# resource :volunteers, only: %i[new create]

			# Team-specific actions
			member do
				get :attendance
				get :plan
				get :edit_plan
				get :roster
				get :edit_roster
				get :slots
				get :targets
				get :edit_targets
			end

			# Team registrations
			resources :registrations, only: %i[index show new create edit update] do
				member do
					patch :send_for_review
					get   :review
					patch :request_information
					patch :approve
					get   :reject_form
					patch :reject
					patch :cancel
				end
			end

			# Team calendar
			scope module: :calendar do
				resources :events do
					member do
						get :attendance
						get :copy
						get :load_chart
						get :athlete_stats
						get :edit_athlete_stats
						get :show_task
						get :add_task
						get :edit_task
					end
				end
			end
		end
	end

	#-------------------------------------
	# Training domain routes
	#-------------------------------------
	scope module: :training do
		resources :drills, only: %i[index show destroy new edit] do
			member do
				get :versions
			end

			collection do
				scope "drafts/:draft_id" do
					patch :update_draft
					post  :discard_draft
					get   :edit_diagram
					get   :load_diagram
					patch :update_diagram
				end
			end
		end
	end

	mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?

	#-------------------------------------
	# Testing hooks
	#-------------------------------------
	if Rails.env.test?
		get "/_test_button_confirmation",
				to: "button_confirmation#show"

		match "/_test_button_submit",
				to: "button_confirmation#show",
				via: %i[post patch delete]
	end

	#-------------------------------------
	# Failsafe sink (must remain the very last route)
	#-------------------------------------
	match "*unmatched",
		to: "application#render_not_found",
		via: :all,
		constraints: ->(req) { !req.path.start_with?("/rails/active_storage") }
end
