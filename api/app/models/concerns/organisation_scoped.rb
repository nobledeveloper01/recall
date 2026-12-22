# Row-scoped multi-tenancy, ported from Baseline.
#
# The default scope means nobody can write Enrolment.all and quietly read
# another organisation's learners: there is no path to the table that is not
# already filtered. Crossing that line has to be deliberate and visible, which
# is what `unscoped_across_organisations` is for — the nightly scheduler job
# genuinely needs it, and it should be obvious in the diff when it is used.
module OrganisationScoped
  extend ActiveSupport::Concern

  class MissingOrganisationError < StandardError; end

  included do
    belongs_to :organisation

    default_scope do
      if Current.organisation_id
        where(organisation_id: Current.organisation_id)
      elsif Thread.current[:recall_allow_cross_organisation]
        all
      else
        raise MissingOrganisationError,
          "#{name} was queried with no Current.organisation. Wrap deliberate " \
          "cross-organisation work in #{name}.unscoped_across_organisations."
      end
    end

    before_validation { self.organisation ||= Current.organisation }

    validate :organisation_must_match_current_request
  end

  class_methods do
    # Uniqueness has to be checked inside the record's OWN organisation, not
    # inside whichever one the current request happens to belong to.
    #
    # Rails' built-in `uniqueness` validator queries through the default scope,
    # which is wrong here in two ways. An administrator acting on organisation B
    # while signed in to A would have the check run against A and let a
    # duplicate through. And with no current organisation at all — seeds, jobs,
    # the console — the fence raises instead of validating.
    def unique_within_organisation(attribute, scope: [], message: "has already been taken")
      validate do
        value = public_send(attribute)
        next if value.blank? || organisation_id.nil?

        clash = self.class.unscoped_across_organisations do
          relation = self.class.where(organisation_id: organisation_id, attribute => value)
          Array(scope).each { |column| relation = relation.where(column => public_send(column)) }
          relation = relation.where.not(id: id) if persisted?
          relation.exists?
        end

        errors.add(attribute, message) if clash
      end
    end

    def unscoped_across_organisations
      previous = Thread.current[:recall_allow_cross_organisation]
      Thread.current[:recall_allow_cross_organisation] = true
      unscoped { yield }
    ensure
      Thread.current[:recall_allow_cross_organisation] = previous
    end
  end

  private

  # Stops a request writing into somebody else's organisation even when the
  # foreign id is supplied explicitly.
  #
  # It respects the same escape hatch as the read fence. Opening
  # `unscoped_across_organisations` is a statement that this code is meant to
  # work across organisations — seeds, an administrator provisioning a new
  # client, a reporting job — and a gate that let the reads through but not the
  # writes would just push that work into raw SQL, where nothing is checked
  # at all.
  def organisation_must_match_current_request
    return if Thread.current[:recall_allow_cross_organisation]
    return if Current.organisation_id.nil?
    return if organisation_id == Current.organisation_id

    errors.add(:organisation_id, "does not belong to the current organisation")
  end
end
