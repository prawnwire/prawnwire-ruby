# frozen_string_literal: true

module Prawnwire
  module Resources
    # The organization's mail domains. Needs the +domains:read+ scope.
    class Domains < Resource
      def list
        data('/domains')
      end
    end

    # The organization's members. Needs the +members:read+ scope.
    class Members < Resource
      def list
        data('/members')
      end
    end

    # The public plans and newsletter tiers. Needs no scope.
    class Plans < Resource
      # => { plans:, newsletter_tiers:, newsletter_larger_volumes: { contact_sales:, above_contacts: } }
      def list
        answer = fetch('/plans')
        answer.merge(plans: answer.fetch(:data)).except(:data)
      end
    end

    # The newsletter lists of the organization.
    class Lists < Resource
      def list
        data('/lists')
      end
    end

    # The custom contact fields of the organization.
    class Fields < Resource
      def list
        data('/fields')
      end
    end

    # The tags in use on contacts, with their counts.
    class Tags < Resource
      def list
        data('/tags')
      end
    end
  end
end
