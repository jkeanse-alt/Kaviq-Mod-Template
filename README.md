# Kaviq Mod Template

Reusable Minecraft mod foundation by Kaviq Studio.

| Minecraft | Fabric | Forge | NeoForge | Game Java |
|---|---|---|---|---|
| 1.20.1 | yes | yes | yes | 17 |
| 1.21.1 | yes | yes | yes | 21 |
| 26.1 | yes | yes | yes | 25 |
| 26.2 | yes | yes | yes | 25 |
| 26.3 | yes | yes | yes | 25 |
| 26.4 | yes | yes | yes | 25 |
| 26.4.1 | yes | yes | yes | 25 |

Install JDK 17, 21 and 25 (Temurin recommended). Legacy Gradle builds
run under JDK 21; modern builds use JDK 25.

## Build

From Windows PowerShell:

```powershell
.\Build-All.ps1
.\Test-All.ps1
.\Build-All.ps1 -Loader fabric -Minecraft 26.4.1
```

Validated artifacts are copied to dist/. Artifact checks do not replace
client and dedicated-server runtime testing.

## New project

Commit all changes to this template first; then:

```powershell
.\Create-Mod.ps1 -Name "Simply Example" -ModId "simplyexample"
```

The generator refuses to overwrite any existing directory. New projects
receive a fresh Git repository and keep the shared build configuration.
Review the mod description, icon, licensing and repository metadata before publishing.

Shared code and resources live in common/. Platform entrypoints and
version-specific code stay in their respective Gradle projects.