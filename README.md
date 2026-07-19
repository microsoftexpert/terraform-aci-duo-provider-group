# 💙 Cisco ACI **Duo Provider Group** Terraform Module

> Manage a Cisco ACI **Duo provider group** — a fabric-wide AAA second-factor policy container (class `aaaDuoProviderGroup`, DN `uni/userext/duoext/duoprovidergroup-{name}`) that layers Cisco Duo multi-factor authentication onto an APIC login domain — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)

## 🧩 Overview

This module manages a single ACI Duo provider group and its metadata tail as one coherent, secure-by-default unit:

- 🔐 **The Duo provider group** (`aci_duo_provider_group.this`) — a fabric-wide AAA security object, addressed by the Distinguished Name `uni/userext/duoext/duoprovidergroup-{name}`, that names the second-factor policy an APIC login domain associates with Cisco Duo.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform` so Terraform-managed objects are identifiable in APIC), `name_alias`, and `description`.
- 🎯 **First-factor linkage** — `auth_choice` (how authorization data is sourced) and `provider_type` (the underlying RADIUS/LDAP protocol Duo is layered onto), plus an optional `ldap_group_map_ref` DN when directory-group authorization is used.
- 📲 **Second-factor method selection** — the ordered `sec_fac_auth_methods` list (push, phone, passcode, or Duo's own `auto` negotiation) offered to the user at login.
- 🔑 **Scope, not credentials** — the Duo provider group is a fabric-root object with no parent DN; APIC authentication and Duo's own account/application configuration are out-of-band, caller concerns and are never module variables.

> 💡 **Why it matters:** this object is the APIC-side anchor that turns on Cisco Duo multi-factor authentication for a login domain. A consistent, identifiable, least-privilege Duo provider group is what a login-domain module composes into its authentication chain — get its first-/second-factor selection wrong and users either can't complete MFA or get a weaker challenge than intended.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  duo["Duo account / application (out of band, Duo-side)"]:::ext
  dpg["terraform-aci-duo-provider-group (this module)"]:::this
  aaa["aci_duo_provider_group - class aaaDuoProviderGroup - DN uni/userext/duoext/duoprovidergroup-{name}"]:::keystone
  ldap["terraform-aci-ldap"]:::sib
  login["terraform-aci-login-domain"]:::sib

  apic -->|"provider configured by caller"| dpg
  duo -->|"Duo application provisioned out of band"| dpg
  dpg -->|"manages"| aaa
  ldap -->|"group_map_dns as ldap_group_map_ref"| dpg
  dpg -->|"id as duo_provider_group_dn"| login

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The Duo provider group is a fabric-root AAA object. It takes no parent DN; it optionally consumes an LDAP
group map's DN from `terraform-aci-ldap` (when directory-group authorization is used), and it emits an `id`
(its own DN) that an APIC login-domain module consumes to actually enforce the second factor at login.

## 🧬 What this module builds

```mermaid
graph TD
  n["duo_provider_group.name (required, immutable)"]:::in
  meta["annotation / name_alias / description"]:::in
  auth["auth_choice / provider_type"]:::in
  ldapref["ldap_group_map_ref (DN, conditional)"]:::in
  sfa["sec_fac_auth_methods (ordered list)"]:::in
  this["aci_duo_provider_group.this (keystone, aaaDuoProviderGroup)"]:::this
  oid["output: id (DN uni/userext/duoext/duoprovidergroup-{name})"]:::out
  onm["output: name"]:::out

  n --> this
  meta --> this
  auth --> this
  ldapref --> this
  sfa --> this
  this --> oid
  this --> onm

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_duo_provider_group` | `this` | 1 (keystone) | The Duo provider group / second-factor policy container (`aaaDuoProviderGroup`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — the Duo provider group is a fabric-root object (no parent DN). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`duo_provider_group.name` is immutable.** Changing it forces replacement — any login domain still
  pointing at the old DN silently loses second-factor enforcement until it is repointed at the new one.
- ℹ️ **`aci_duo_provider_group` is a classic (SDKv2) resource.** Every argument is a flat string/list
  attribute; a live enum probe reports errors as `expected X to be one of [...], got ...`, not the
  plugin-framework's `Attribute X value must be one of` phrasing. There is no typed `relation_to_*`
  attribute on this resource — `ldap_group_map_ref` is a plain DN string.
- ⚠️ **`auth_choice = "LdapGroupMap"` needs `ldap_group_map_ref`.** Leaving it `null` produces an object
  APIC will accept at apply but that cannot resolve directory-group authorization at login time. This
  module enforces the pairing with a plan-time `validation {}` rather than deferring the failure.
- ℹ️ **`sec_fac_auth_methods` is order-sensitive.** The provider negotiates methods in the order given;
  `["auto"]` alone defers entirely to Duo's own client-side negotiation (push, then phone, then passcode).
- ℹ️ **No `parent_dn` / `tenant_dn` attribute exists on this resource at all.** Unlike most ACI objects, the
  Duo provider group sits directly under the fixed `uni/userext/duoext` container — this module
  intentionally takes no parent-DN variable.
- ℹ️ **`id` is the DN** (`uni/userext/duoext/duoprovidergroup-{name}`), computed by APIC at create. It is
  the value a login-domain module consumes to bind this group into a login realm.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / delete / modify a Duo provider group:** the `admin` role (or a custom role with the `aaa`
  (Security Management) privilege bit, **write**) in the `all` security domain. AAA/authentication
  configuration is fabric infrastructure and cannot be delegated to a tenant-scoped security domain.
- **Referenced LDAP group map:** **read** on the group map targeted by `ldap_group_map_ref`.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g.
`ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the
  provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the
  provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- A Duo account, application, and integration already provisioned on the Duo side — this module only names
  the APIC-side policy container it plugs into; it never creates or holds Duo API credentials.
- If `auth_choice = "LdapGroupMap"`, the referenced LDAP group map (`aaaLdapGroupMap`) must already exist so
  the provider's DN validation passes.
- An APIC login domain that references this Duo provider group, so the second factor actually takes effect
  during login (out of scope for this module).

## 📁 Module Structure

```
terraform-aci-duo-provider-group/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # the duo_provider_group object — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_duo_provider_group.this (keystone) + metadata tail
├── outputs.tf       # id (the DN) first, then name
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name = "duo-radius-mfa"
  }
}

output "duo_provider_group_dn" {
  value = module.duo_provider_group.id # pass this to a login-domain module
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `duo_provider_group.ldap_group_map_ref` | `string` (DN), optional | `terraform-aci-ldap` (`group_map_dns[*]`) — only when `auth_choice = "LdapGroupMap"` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Duo provider group DN (`uni/userext/duoext/duoprovidergroup-{name}`) — primary reference | an APIC login-domain module binding this group into a login realm |
| `name` | Duo provider group name | composition / audit |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a Duo provider group with secure defaults</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name = "duo-radius-mfa"
  }
}
```

> 💡 The minimal call creates only the Duo provider group. `annotation` is preserved as `orchestrator:terraform`, `auth_choice` defaults to `CiscoAVPair`, `provider_type` defaults to `radius`, and `sec_fac_auth_methods` defaults to `["auto"]` — nothing permissive is introduced.
</details>

<details><summary><strong>2 · Description and GUI alias</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name        = "duo-radius-mfa"
    name_alias  = "Duo MFA (RADIUS)"
    description = "Second-factor policy for the corporate RADIUS login domain"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>3 · A custom annotation marker</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name       = "duo-radius-mfa"
    annotation = "orchestrator:terraform:identity-team"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>4 · Explicit RADIUS first factor (default, stated explicitly)</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name          = "duo-radius-mfa"
    auth_choice   = "CiscoAVPair"
    provider_type = "radius"
  }
}
```

> ℹ️ `provider_type = "radius"` layers Duo onto a RADIUS first-factor provider (see `terraform-aci-radius`); `auth_choice = "CiscoAVPair"` sources RBAC/authorization data from the Cisco AV-Pair the RADIUS server returns.
</details>

<details><summary><strong>5 · LDAP first factor</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name          = "duo-ldap-mfa"
    provider_type = "ldap"
  }
}
```

> ℹ️ `provider_type = "ldap"` layers Duo onto an LDAP first-factor provider (see `terraform-aci-ldap`) instead of RADIUS. `auth_choice` still defaults to `CiscoAVPair` unless directory-group authorization is needed (see the next example).
</details>

<details><summary><strong>6 · Directory-group authorization via an LDAP group map</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name               = "duo-ldap-groupmap-mfa"
    provider_type      = "ldap"
    auth_choice        = "LdapGroupMap"
    ldap_group_map_ref = "uni/userext/ldapext/ldapgroupmap-network-admins"
  }
}
```

> ⚠️ `auth_choice = "LdapGroupMap"` requires `ldap_group_map_ref` — this module rejects the combination at plan time if the reference is missing, rather than letting login fail later. The referenced group map must exist (`validate_relation_dn`, provider default `true`).
</details>

<details><summary><strong>7 · Push-first second factor</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name                 = "duo-radius-mfa"
    sec_fac_auth_methods = ["push", "phone", "passcode"]
  }
}
```

> 💡 Order matters: the provider negotiates in the order given. This ordering prefers Duo Push, falls back to a phone call, then a passcode.
</details>

<details><summary><strong>8 · Passcode-only second factor</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name                 = "duo-radius-mfa-passcode"
    sec_fac_auth_methods = ["passcode"]
  }
}
```

> ℹ️ Useful for out-of-band operators (e.g. break-glass automation accounts) that cannot receive a push or phone call — a hardware/software passcode token is the only accepted second factor.
</details>

<details><summary><strong>9 · Leaving second-factor selection to Duo's own negotiation</strong></summary>

```hcl
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name                 = "duo-radius-mfa"
    sec_fac_auth_methods = ["auto"]
  }
}
```

> 💡 `["auto"]` is this module's default — it defers entirely to Duo's own client-side negotiation (typically push, then phone, then passcode) and needs no further configuration.
</details>

<details><summary><strong>10 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to AAA/security management only —
# not a fabric-wide tenant admin — for maintaining authentication objects.
provider "aci" {
  # username    = "svc-aaa-admin"       # admin role, or a custom role with the
  #                                     # aaa privilege bit, write, in the
  #                                     # "all" security domain
  # private_key = var.apic_private_key  # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "duo_provider_group" {
  source             = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"
  duo_provider_group = { name = "duo-radius-mfa" }
}
```

> 🔒 AAA/authentication configuration is fabric infrastructure and cannot be delegated to a tenant-scoped security domain — scope the login to the `aaa` privilege bit rather than a broad fabric-admin role where the platform allows it. Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>11 · Many Duo provider groups from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  duo_provider_groups = {
    "duo-radius-mfa"    = { name = "duo-radius-mfa", provider_type = "radius" }
    "duo-ldap-mfa"      = { name = "duo-ldap-mfa", provider_type = "ldap" }
    "duo-passcode-only" = { name = "duo-passcode-only", sec_fac_auth_methods = ["passcode"] }
  }
}

module "duo_provider_groups" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"
  for_each = local.duo_provider_groups

  duo_provider_group = each.value
}

output "duo_provider_group_dns" {
  value = { for k, m in module.duo_provider_groups : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage several Duo provider groups (one per login domain or authentication posture) from a single, auditable map.
</details>

<details><summary><strong>12 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "duo_provider_group" {
  source             = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"
  duo_provider_group = { name = "duo-radius-mfa" }
}

output "duo_provider_group_dn"   { value = module.duo_provider_group.id }   # uni/userext/duoext/duoprovidergroup-duo-radius-mfa
output "duo_provider_group_name" { value = module.duo_provider_group.name }
```

</details>

<details><summary><strong>13 · Wiring an LDAP group map into the Duo provider group</strong></summary>

```hcl
module "ldap" {
  source       = "git::https://github.com/microsoftexpert/terraform-aci-ldap.git?ref=v1.0.0"
  ldap_provider = { name = "ldap01.example.com", type = "ldap" }
  group_maps    = { "network-admins" = { name = "network-admins" } }
}

module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name               = "duo-ldap-groupmap-mfa"
    provider_type      = "ldap"
    auth_choice        = "LdapGroupMap"
    ldap_group_map_ref = module.ldap.group_map_dns["network-admins"]
  }
}
```

> ℹ️ `ldap_group_map_ref` takes the group map's DN — sourced here as `module.ldap.group_map_dns["network-admins"]` — not a bare name, keeping the reference explicit and DN-validated by the provider.
</details>

<details><summary><strong>14 · Two Duo provider groups, differentiated by login-domain posture</strong></summary>

```hcl
module "duo_radius" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name                 = "duo-radius-staff-mfa"
    provider_type        = "radius"
    sec_fac_auth_methods = ["push", "phone"]
  }
}

module "duo_breakglass" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name                 = "duo-breakglass-passcode"
    provider_type        = "radius"
    sec_fac_auth_methods = ["passcode"]
  }
}
```

> 💡 Author one Duo provider group per authentication posture — a push-first group for interactive staff logins and a passcode-only group for a break-glass/automation login domain — rather than overloading a single group with mixed intent.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — LDAP group map → Duo provider group → login domain</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The LDAP provider and a directory group map (owned by terraform-aci-ldap).
module "ldap" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-ldap.git?ref=v1.0.0"
  ldap_provider = { name = "ldap01.example.com", type = "ldap" }
  group_maps    = { "network-admins" = { name = "network-admins" } }
}

# 2) The Duo provider group — this module — layered onto that LDAP provider,
#    authorizing by directory group.
module "duo_provider_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-duo-provider-group.git?ref=v1.0.0"

  duo_provider_group = {
    name                 = "duo-ldap-groupmap-mfa"
    provider_type        = "ldap"
    auth_choice          = "LdapGroupMap"
    ldap_group_map_ref   = module.ldap.group_map_dns["network-admins"]
    sec_fac_auth_methods = ["push", "phone", "passcode"]
  }
}

# 3) A login domain that binds the Duo provider group's DN into its realm,
#    turning on MFA for that login path (owned by terraform-aci-login-domain).
module "login_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-login-domain.git?ref=v1.0.0"

  login_domain = {
    name                   = "corp-ldap-mfa"
    realm                  = "ldap"
    duo_provider_group_dn  = module.duo_provider_group.id
  }
}

output "duo_provider_group_dn" { value = module.duo_provider_group.id }
```

> 🏗️ One LDAP group map and one Duo provider group in; a fully second-factor-enforced login domain out. Every module in the chain wires the previous one's DN output into its own input — the Duo provider group is the single source of identity for the second-factor policy the login domain enforces.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `duo_provider_group` | `object({...})` | ✅ | — | The Duo provider group: `name` (required, immutable) plus the metadata tail, first-factor linkage, and second-factor method list. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "duo_provider_group" {
  type = object({
    name = string # REQUIRED, immutable (force-new), 1-64 chars

    annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias  = optional(string, null)                     # GUI display alias
    description = optional(string, null)                     # free-form description

    auth_choice   = optional(string, "CiscoAVPair") # CiscoAVPair | LdapGroupMap
    provider_type = optional(string, "radius")      # ldap | radius

    ldap_group_map_ref = optional(string, null) # DN of an aaaLdapGroupMap; required when auth_choice = LdapGroupMap

    sec_fac_auth_methods = optional(list(string), ["auto"]) # auto | passcode | phone | push, ordered
  })
  # validation: name is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$ (ACI naming rules);
  # auth_choice, provider_type, and each sec_fac_auth_methods value are enum-constrained;
  # ldap_group_map_ref is required when auth_choice = "LdapGroupMap".
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Duo provider group Distinguished Name (`uni/userext/duoext/duoprovidergroup-{name}`) | Primary cross-module reference — pass to a login-domain module. |
| `name` | Duo provider group name | For composition / audit. |

## 🧠 Architecture Notes

- **One keystone, no children.** `aci_duo_provider_group.this` is the single resource. The object names a
  policy container; the login domain that actually enforces it, and any referenced LDAP group map, are
  owned by their own modules and referenced by DN — keeping this module small and composable.
- **Classic (SDKv2) shape.** Every argument — including `ldap_group_map_ref` and `sec_fac_auth_methods` — is
  a flat string/list attribute, not a typed `relation_to_*` object. There is nothing to convert to the
  provider's nested-object form; the module passes values through directly after validation.
- **No metadata lists.** Unlike some migrated resources, this classic resource exposes no `annotations` /
  `tags` list and no `owner_key` / `owner_tag` fields — the schema slice used to author this module has
  neither, so none are modeled (never invented).
- **Immutable identity.** `duo_provider_group.name` is force-new: a rename destroys and recreates the
  object, and any login domain still referencing its old DN silently stops enforcing the second factor
  until repointed. The two `validation` blocks reject names that violate the ACI length/character rules at
  plan time.
- **Cross-field enforcement.** A `validation {}` block ties `auth_choice = "LdapGroupMap"` to a non-null
  `ldap_group_map_ref` at plan time, catching a configuration that would otherwise apply cleanly but fail
  silently at login.
- **Secure by omission.** The minimal call preserves the `orchestrator:terraform` annotation, defaults to
  the provider's own conservative first-factor pairing (`CiscoAVPair` / `radius`), and leaves second-factor
  selection at `["auto"]` — nothing permissive is created by default.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `duo_provider_group.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `auth_choice` / `provider_type` | `CiscoAVPair` / `radius` — the provider's own conservative first-factor pairing | Set `provider_type = "ldap"` and/or `auth_choice = "LdapGroupMap"` deliberately, with `ldap_group_map_ref` set. |
| `ldap_group_map_ref` | `null` — no directory-group authorization forced | Set it (required whenever `auth_choice = "LdapGroupMap"`, enforced at plan time). |
| `sec_fac_auth_methods` | `["auto"]` — defers to Duo's own client-side negotiation, nothing hard-coded | Set an explicit ordered list (e.g. `["push", "phone", "passcode"]`) to control the challenge order. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the Duo provider group carries no Duo API keys or credentials; those live in Duo's own out-of-band configuration. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a
  sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply
  happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `duo_provider_group` object type, runs the
  `name`/enum/cross-field validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of
  `ldap_group_map_ref` (server-side `validate_relation_dn`), APIC-side name-collision checks, whether a
  login domain actually enforces the second factor at login, and the computed DN returned as `id`.

## 💬 Example Output

```text
$ terraform output
id   = "uni/userext/duoext/duoprovidergroup-duo-radius-mfa"
name = "duo-radius-mfa"
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `duo_provider_group.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `duo_provider_group.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `duo_provider_group.auth_choice must be one of: CiscoAVPair, LdapGroupMap` | Typo or unsupported value | Use exactly `CiscoAVPair` or `LdapGroupMap`. |
| `duo_provider_group.ldap_group_map_ref is required when duo_provider_group.auth_choice = "LdapGroupMap"` | `auth_choice = "LdapGroupMap"` set without `ldap_group_map_ref` | Set `ldap_group_map_ref` to the group map's DN, or leave `auth_choice` at its default. |
| Changing `name` wants to destroy/recreate the object | `duo_provider_group.name` is immutable (force-new) | Treat a rename as a migration; repoint any login domain at the new DN after apply. |
| Apply fails validating the LDAP group map reference | `ldap_group_map_ref` targets a group map that does not exist | Create the LDAP group map first (or in the same apply); do not disable `validate_relation_dn`. |
| Login domain shows Duo configured but users are never challenged | No login domain actually references this group's DN | Wire this module's `id` into the login-domain module's Duo-provider-group input. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_duo_provider_group`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/duo_provider_group)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — class `aaaDuoProviderGroup` (the Duo second-factor policy container).
- Sibling modules: `terraform-aci-ldap`, `terraform-aci-radius`, `terraform-aci-rsa-provider`, `terraform-aci-login-domain`, `terraform-aci-security-domain`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
