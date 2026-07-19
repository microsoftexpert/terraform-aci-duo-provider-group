# SCOPE.md — terraform-aci-duo-provider-group

## Design intent

This module manages a single Cisco ACI **Duo provider group** (`aci_duo_provider_group`, class
`aaaDuoProviderGroup`, DN `uni/userext/duoext/duoprovidergroup-{name}`) — a fabric-wide AAA security object
that names the second-factor policy an APIC login domain layers Cisco Duo onto. A Duo provider group owns no
configuration beyond its own identity, first-factor linkage, and second-factor method selection; it composes
into the authentication chain by name/DN, never by nesting other objects under it. This module keeps that
unit small, identifiable (the `orchestrator:terraform` annotation is preserved), and secure by default.

## In scope

- `aci_duo_provider_group.this` — the Duo provider group (single keystone). Includes the metadata tail
  (`annotation`, `name_alias`, `description`), the first-factor selection (`auth_choice`, `provider_type`,
  `ldap_group_map_ref`), and the second-factor method list (`sec_fac_auth_methods`).

## Out of scope / consumed by DN

- The **LDAP group map** referenced by `ldap_group_map_ref` (when `auth_choice = "LdapGroupMap"`) is owned
  by `terraform-aci-ldap` and consumed here by DN.
- Any **APIC login domain** that associates this Duo provider group with a login realm is owned by its own
  module and consumes this module's `id` by reference — this module never creates a login domain.
- The **Cisco Duo Auth Proxy / Duo Admin Panel** side of the integration (Duo's own account, application,
  and secret-key configuration) is entirely out of band — this object only names the APIC-side policy
  container; it carries no Duo API credentials.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `duo_provider_group.ldap_group_map_ref` | string (DN), optional | `terraform-aci-ldap` (`group_map_dns[*]` output) — required only when `auth_choice = "LdapGroupMap"` |

The Duo provider group is a fabric-root AAA object — it takes **no** parent DN, and it never takes
credentials, Duo API keys, or the APIC URL (those are provider/caller configuration or Duo-side, out of
band).

## 🔑 Required APIC Roles & Privileges

- **Create / delete / modify a Duo provider group:** the `admin` role (or a custom role with the `aaa`
  (Security Management) privilege bit, **write**) in the `all` security domain. AAA/authentication
  configuration is fabric infrastructure, not tenant-scoped, so it cannot be delegated to a
  tenant-scoped security domain.
- **Referenced LDAP group map:** **read** on the group map targeted by `ldap_group_map_ref`.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module).
- In production, the provider set with `insecure = false` and proper CA trust.
- A Duo account, application, and integration already provisioned on the Duo side — this module only
  names the APIC-side policy container it plugs into; it does not create or hold Duo API credentials.
- If `auth_choice = "LdapGroupMap"`, the referenced LDAP group map (`aaaLdapGroupMap`) must already exist so
  the provider's DN validation passes.
- An APIC login domain that references this Duo provider group, so the second factor actually takes effect
  during login (out of scope for this module).

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Duo provider group DN (`uni/userext/duoext/duoprovidergroup-{name}`) | An APIC login-domain module that binds this group into a login realm |
| `name` | Duo provider group name | composition / audit |

## Provider gotchas

- `name` is immutable (force-new) — a change replaces the object and any login domain still pointing at its
  old DN loses second-factor enforcement until it is repointed.
- `aci_duo_provider_group` is a **classic (SDKv2)** resource: every argument is a flat string/list attribute
  verified live as `expected X to be one of [...], got ...` errors, not the plugin-framework's `Attribute X
  value must be one of` phrasing. There is no typed `relation_to_*` attribute — `ldap_group_map_ref` is a
  plain DN string.
- `auth_choice = "LdapGroupMap"` without a valid `ldap_group_map_ref` leaves the object non-functional for
  login; this module enforces the pairing with a plan-time `validation {}` rather than deferring the failure
  to a login attempt.
- `sec_fac_auth_methods` is an ordered list — the provider negotiates methods in the order given, and
  `"auto"` alone defers entirely to Duo's own client-side negotiation.
- This resource takes no `parent_dn`/`tenant_dn` attribute at all (unlike most ACI objects); it sits directly
  under the fixed `uni/userext/duoext` container, so this module intentionally has no parent-DN input.

## Design decisions

- Per this module suite's standalone-keystone convention, the single resource is
  `aci_duo_provider_group.this` and its `id` (the DN) is emitted first for cross-module wiring.
- Per this suite's secure-by-default convention, the minimal call preserves the `orchestrator:terraform`
  annotation, defaults the first factor to `CiscoAVPair`/`radius` (the provider's own conservative default),
  and leaves second-factor method selection at `["auto"]` — nothing permissive by omission.
- Per this suite's type-is-the-contract convention, every enum (`auth_choice`, `provider_type`,
  `sec_fac_auth_methods`) is constrained by a `validation {}` block using values confirmed against the live
  provider schema, and the `auth_choice` / `ldap_group_map_ref` pairing is cross-validated at plan time.
- Per this suite's scope convention, the Duo provider group takes no parent DN and no provider
  configuration — scope is the object's own fabric-root DN, and both APIC authentication and Duo's own
  account/API configuration are out-of-band, caller concerns.
