output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the Duo provider group —
    uni/userext/duoext/duoprovidergroup-{name}. This is the primary
    cross-module reference: pass it to whatever module associates a Duo
    provider group with an APIC login domain's realm (e.g. a login-domain
    module's duo_provider_group_dn-style input).
  EOT
  value       = aci_duo_provider_group.this.id
}

output "name" {
  description = "The Duo provider group name (aaaDuoProviderGroup.name)."
  value       = aci_duo_provider_group.this.name
}
