module ShortenedModelName
	extend ActiveSupport::Concern

	class_methods do
		def model_name
			@_legacy_model_name ||= ActiveModel::Name.new(self, nil, name.demodulize)
		end
	end
end
