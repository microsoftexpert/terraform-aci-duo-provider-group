variable "duo_provider_group" {
  description = <<-EOT
    The Cisco Duo provider group to manage (resource aci_duo_provider_group,
    class aaaDuoProviderGroup, DN uni/userext/duoext/duoprovidergroup-{name}).

    A Duo provider group is a fabric-wide AAA security object — it lives
    directly under the fixed uni/userext/duoext container and takes no parent
    DN. It names the second-factor policy that an APIC login domain (or a
    RADIUS/LDAP first-factor provider) associates with Cisco Duo for
    multi-factor authentication. The minimal call (only `name`) produces the
    safe object: the Terraform orchestrator annotation is preserved, the
    first factor defaults to the Cisco AV-Pair method, the auth-provider type
    defaults to RADIUS, and second-factor method selection is left to Duo's
    own "auto" negotiation — no permissive posture is introduced.

    object({
      name = string # REQUIRED. Duo provider group name; immutable — a change forces replacement. 1-64 chars.

      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.

      auth_choice   = optional(string, "CiscoAVPair") # CiscoAVPair | LdapGroupMap. How first-factor authorization data is sourced.
      provider_type = optional(string, "radius")      # ldap | radius. The first-factor auth-provider protocol Duo is layered onto.

      ldap_group_map_ref = optional(string, null) # DN of an aaaLdapGroupMap (see terraform-aci-ldap). REQUIRED when auth_choice = "LdapGroupMap".

      sec_fac_auth_methods = optional(list(string), ["auto"]) # auto | passcode | phone | push. Second-factor methods offered to the user, in order.
    })
  EOT

  type = object({
    name = string

    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)

    auth_choice   = optional(string, "CiscoAVPair")
    provider_type = optional(string, "radius")

    ldap_group_map_ref = optional(string, null)

    sec_fac_auth_methods = optional(list(string), ["auto"])
  })

  validation {
    condition     = length(var.duo_provider_group.name) >= 1 && length(var.duo_provider_group.name) <= 64
    error_message = "duo_provider_group.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.duo_provider_group.name))
    error_message = "duo_provider_group.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }

  validation {
    condition     = contains(["CiscoAVPair", "LdapGroupMap"], var.duo_provider_group.auth_choice)
    error_message = "duo_provider_group.auth_choice must be one of: CiscoAVPair, LdapGroupMap (verified against the live provider schema)."
  }

  validation {
    condition     = contains(["ldap", "radius"], var.duo_provider_group.provider_type)
    error_message = "duo_provider_group.provider_type must be one of: ldap, radius (verified against the live provider schema)."
  }

  validation {
    condition = alltrue([
      for m in var.duo_provider_group.sec_fac_auth_methods : contains(["auto", "passcode", "phone", "push"], m)
    ])
    error_message = "duo_provider_group.sec_fac_auth_methods values must each be one of: auto, passcode, phone, push (verified against the live provider schema)."
  }

  validation {
    condition     = var.duo_provider_group.auth_choice != "LdapGroupMap" || var.duo_provider_group.ldap_group_map_ref != null
    error_message = "duo_provider_group.ldap_group_map_ref is required when duo_provider_group.auth_choice = \"LdapGroupMap\" — the provider has no directory group map to authorize against otherwise."
  }
}
