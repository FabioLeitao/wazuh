# Wazuh agent v5.0.0 on Alpine (musl): reproduction and upstream notes

Base: tag `v5.0.0` (d474bba). Host: Alpine 3.23 container, GCC 15.2.0, x86_64, podman.
Branch: `fix/agent-build-musl-gcc15`. Patch: `contrib/alpine/0001-agent-build-on-musl.patch`.

## Reproduce
    git clone --branch v5.0.0 https://github.com/wazuh/wazuh.git && cd wazuh
    git apply 0001-agent-build-on-musl.patch      # keep the two scripts below in contrib/alpine/
    podman run --rm --userns=host --user 0 -v "$PWD":/src alpine:3.23 sh /src/contrib/alpine/build-alpine.sh
    podman run --rm --userns=host --user 0 -v "$PWD":/src alpine:3.23 sh /src/contrib/alpine/smoke.sh

## What the patch changes
| File | Cause | Change |
|---|---|---|
| external/CMakeLists.txt (libdb) | GCC 15 defaults to C23; `int (*)()` | `-std=gnu99` |
| data_provider/CMakeLists.txt | sysinfo may build before libdb | `add_dependencies` |
| external/CMakeLists.txt (rpm) | musl has no GLOB_BRACE | define as 0 when missing |
| wrappers/.../musl_compat.hpp (new), group/passwd wrappers | no get*ent_r / fget*ent_r on musl | replacements (test: shim_test.cpp) |
| wrappers/.../pread_wrapper.hpp | no pread64 on musl | pread, 64-bit off_t |
| logged_in_users_linux.cpp | no _PATH_UTMPX | define fallback |
| client-agent/.../syncIntake.cpp | missing include | sys/time.h |
| rootcheck/src/os_string.c | no a.out.h | non-glibc Linux uses the local struct |
| filesystem_wrapper_unix.cpp | missing include | fcntl.h |
| packages/packageLinuxApk.hpp (new), packageLinuxDataRetriever.h | 5.0 reads only dpkg, rpm, snap: `"packages": null` on Alpine | read /lib/apk/db/installed (tested: 60 of 60) |

The libdb and sysinfo hunks come from wazuh/wazuh#42975 (Miguevrgo; original fix by sohankanna in #41766,
tested by vitaly-zdanevich). Credit them.

## Known limits
- utmpx is a stub on musl: the logged-in users inventory is empty.
- rpm globs lose brace expansion on musl.
- External dependencies are built from source (`EXTERNAL_SRC_ONLY=yes`).

## Upstream status (checked 2026-12-24)
- #42975 and #42976 were closed unmerged on 2026-12-23: Linux builds with external dependencies from
  source will not be supported in future versions (comment on #28629). A build PR is likely to be declined.
- Open: #38593 (musl/zig investigation, 6.0) and #25636 (agent 4.9.0 on Alpine).

## Before any PR or comment
1. Clean-tree build from scratch with the patch. DONE 2026-12-24 (rc=0).
   Start-up smoke test of the five daemons: DONE 2026-12-24.
2. Enrolment against a manager, inventory and vulnerability scan: DONE 2026-12-24.
3. Signed commits (upstream requires them), co-author trailers for the libdb hunk.
4. Comment on #38593 first and ask whether they want the musl source changes; open the PR only if they do.

## APK package
    podman run --rm --userns=host --user 0 -v "$PWD":/src alpine:3.23 sh /src/contrib/alpine/build-apk.sh
    podman run --rm --userns=host --user 0 -v "$PWD":/src alpine:3.23 sh /src/contrib/alpine/test-apk.sh

Result 2026-12-24: wazuh-agent-5.0.0-r0.apk (12 MB, out/aport/x86_64/) builds from the official tag tarball plus
the patch, installs on a clean Alpine 3.23 and the five daemons run with no errors (enrolment aside).

abuild gotchas: `apk update` before `abuild -r`; `CMAKE_GENERATOR="Unix Makefiles"` (abuild defaults to Ninja);
`abuild-keygen -i` needs doas/sudo, so copy the public key by hand in a root container.

Tested on a real host: OpenRC start and upgrade r0 to r1 (with /var/ossec/etc backed up and restored).
Not tested: package removal, reboot persistence, active response. apk only protects /etc by default, so check
that an upgrade keeps /var/ossec/etc (may need /etc/apk/protected_paths.d).

## glibc regression check (2026-12-24)
`build-glibc.sh` in ubuntu:24.04: rc=0, sysinfo_test_tool lists 270 deb packages.
Vulnerability matching of "apk" packages on the manager: scan completed with findings (accuracy not reviewed).

## Runtime on a real host (Alpine 3.23, manager 5.0.0)
- r0: wazuh-agentd segfaulted as soon as the manager answered (fault address == sp): musl thread stack is 128 KiB.
- r1: executables linked with -Wl,-z,stack-size=8388608 (src/CMakeLists.txt, non-glibc only). Five daemons running,
  inventory synchronised (528 packages), vulnerability scan completed on the manager.
- install.sh wrote the staging directory into ossec.conf (active-responses.log localfile); APKBUILD now strips it.
