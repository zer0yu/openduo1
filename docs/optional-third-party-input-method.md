# Optional third-party input-method packages

Decision date: 2026-11-25.

WowType is an optional user-preferred input-method package for local device
experimentation. It is **not** distributed by OpenDuo1 and must not be copied
into release artifacts, public rootfs images or public Git history. The local
audit sample remains outside the repository in the workspace-local
`build/quarantine/` area.

Integration ownership decision: input-method/session integration belongs to
`OpenDuo1` system integration, not to the low-level compositor UI repository.
If persistent configuration is needed, keep only original configuration or
documentation here; do not vendor the closed-source `.deb` or extracted
proprietary files.

Any future public documentation should tell users to obtain the software
through a legitimate upstream/vendor channel and should not redistribute the
package.
