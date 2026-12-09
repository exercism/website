module ReactComponents
  module Common
    class FlairChip < ReactComponent
      initialize_with :flair

      def to_s
        return if flair.blank?

        super("common-flair-chip", { flair: })
      end
    end
  end
end
