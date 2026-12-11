# frozen_string_literal: true

module Prawnwire
  module Resources
    # Addresses the organization will not send to, on the +outbound+ stream.
    class Suppressions < Resource
      PATH = '/message-streams/outbound/suppressions'

      # Suppressed addresses: +[{ email_address:, suppression_reason:, origin:, created_at: }]+. Needs +email:read+.
      # +reason+ and +origin+ are the API's names (+'HardBounce'+, +'Recipient'+); dates are Times or strings.
      def list(reason: nil, origin: nil, from_date: nil, to_date: nil, email_address: nil)
        fetch("#{PATH}/dump", SuppressionReason: reason, Origin: origin, fromdate: from_date, todate: to_date,
                              EmailAddress: email_address).fetch(:suppressions)
      end

      # Suppress addresses (a String or an array). Returns +[{ email_address:, status:, message: }]+, one per
      # address; an address that is not valid has status +"Failed"+. Needs +email:send+.
      def create(addresses)
        change(PATH, addresses)
      end

      # Reactivate addresses so mail to them is sent again. Same result as #create. Needs +email:send+.
      def delete(addresses)
        change("#{PATH}/delete", addresses)
      end

      private

      def change(path, addresses)
        entries = Array(addresses).map { |address| { 'EmailAddress' => address } }
        submit(:post, path, { 'Suppressions' => entries }).fetch(:suppressions)
      end
    end
  end
end
