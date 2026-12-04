FROM ghcr.io/ublue-os/bluefin-dx:stable

# Nix needs a top-level /nix mountpoint.
# On composefs systems this must exist in the immutable image.
RUN install -d -m 0755 -o root -g root /nix

# ZeroTier One from ZeroTier's upstream RPM repo (not packaged in Fedora).
# The repo is removed afterwards so it doesn't stay enabled on the final image.
RUN --mount=type=cache,dst=/var/cache \
    --mount=type=tmpfs,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    set -eux; \
    rpm --import 'https://download.zerotier.com/contact%40zerotier.com.gpg'; \
    printf '%s\n' \
      '[zerotier]' \
      'name=ZeroTier, Inc. RPM Release Repository' \
      "baseurl=https://download.zerotier.com/redhat/fc/$(rpm -E %fedora)" \
      'enabled=1' \
      'gpgcheck=1' \
      > /etc/yum.repos.d/zerotier.repo; \
    dnf5 install -y zerotier-one; \
    rm -f /etc/yum.repos.d/zerotier.repo; \
    rm -rf /run/dnf /var/lib/dnf/repos; \
    # /var is only seeded on first deploy, so recreate the state dir and the
    # package's helper symlinks at boot instead of shipping them in the image.
    rm -rf /var/lib/zerotier-one; \
    printf '%s\n' \
      'd /var/lib/zerotier-one 0700 root root -' \
      'L /var/lib/zerotier-one/zerotier-cli - - - - ../../../usr/sbin/zerotier-one' \
      'L /var/lib/zerotier-one/zerotier-idtool - - - - ../../../usr/sbin/zerotier-one' \
      'L /var/lib/zerotier-one/zerotier-one - - - - ../../../usr/sbin/zerotier-one' \
      > /usr/lib/tmpfiles.d/zerotier-one.conf; \
    printf '%s\n' \
      'u zerotier-one - "ZeroTier One" /var/lib/zerotier-one /sbin/nologin' \
      > /usr/lib/sysusers.d/zerotier-one.conf; \
    systemctl enable zerotier-one.service

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
