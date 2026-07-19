# ── Keystone: the Duo provider group ─────────────────────────────────────────
# The Duo provider group (aaaDuoProviderGroup) is a fabric-wide AAA security
# object; its id is the Distinguished Name (DN)
# uni/userext/duoext/duoprovidergroup-{name}. It lives directly under the
# fixed uni/userext/duoext container — there is no parent DN to wire. `name`
# is immutable — a change forces a new object. This is a classic (SDKv2)
# resource: every field is a flat string/list attribute, verified against the
# live provider schema; there are no typed relation_to_* attributes to model.
resource "aci_duo_provider_group" "this" {
  name = var.duo_provider_group.name

  annotation  = var.duo_provider_group.annotation
  name_alias  = var.duo_provider_group.name_alias
  description = var.duo_provider_group.description

  auth_choice   = var.duo_provider_group.auth_choice
  provider_type = var.duo_provider_group.provider_type

  ldap_group_map_ref = var.duo_provider_group.ldap_group_map_ref

  sec_fac_auth_methods = var.duo_provider_group.sec_fac_auth_methods
}
