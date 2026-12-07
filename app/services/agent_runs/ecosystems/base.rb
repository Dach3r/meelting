require "json"

module AgentRuns
  module Ecosystems
    class Base
      VERSION = /\A\d+(?:\.\d+){0,2}\z/
      TAG = /\A[\w.\-]+\z/

      def self.version(value, default)
        value = value.to_s.strip
        VERSION.match?(value) ? value : default
      end

      def self.tag(value, default)
        value = value.to_s.strip
        TAG.match?(value) ? value : default
      end

      def self.json_object(content)
        parsed = JSON.parse(content.to_s)
        parsed if parsed.is_a?(Hash)
      rescue JSON::ParserError
        nil
      end

      def self.manifests(source, names)
        names.each_with_object({}) do |name, files|
          content = source.read(name)
          files[name] = content if content
        end
      end

      def self.services_for(postgres)
        postgres ? ["postgres"] : []
      end
    end
  end
end
