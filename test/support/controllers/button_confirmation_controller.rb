# test/support/controllers/button_confirmation_controller.rb
class ButtonConfirmationController < ApplicationController
	skip_before_action :authenticate_user!, raise: false

	def show
		render inline: <<~ERB, layout: "application"
			<%= form_with url: "/_test_button_submit", method: :post do %>
				<%= render ButtonComponent.new(kind: :save) %>
			<% end %>

			<%= form_with url: "/_test_button_submit", method: :post do %>
				<%= render ButtonComponent.new(kind: :import) %>
			<% end %>

			<%= render ButtonComponent.new(kind: :delete, url: "/_test_button_submit", name: "Test Item") %>
			<%= render ButtonComponent.new(kind: :anonymize, url: "/_test_button_submit", name: "Test Item") %>
			<%= render ButtonComponent.new(kind: :clear, url: "/_test_button_submit", name: "Test Item") %>
		ERB
	end
end
