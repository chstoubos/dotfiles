#!/usr/bin/env bash
# Installs SDDM with the arch-hypr theme and makes it the login manager.
# For Arch Linux. Takes effect on the next boot.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
theme=/usr/share/sddm/themes/arch-hypr
conf=/etc/sddm.conf.d/theme.conf
logo=/usr/share/pixmaps/archlinux-logo.svg

[ "$EUID" -eq 0 ] || exec sudo bash "$here/install.sh"

echo ":: Updating the system and installing packages"
pacman -Syu --needed sddm qt6-svg ttf-jetbrains-mono-nerd

echo ":: Installing the theme to $theme"
install -d "$theme"
install -m 644 "$here"/arch-hypr/* "$theme/"
if [ -f "$logo" ]; then
  # Arch blue -> the theme's accent, and without the two shapes of the "TM"
  sed -e 's/#1793d1/#7daea3/g' -e '/<path d="m235\.17 /d' -e '/<path d="m239\.14 /d' "$logo" > "$theme/logo.svg"
  chmod 644 "$theme/logo.svg"
else
  echo "!! $logo not found: continuing without a logo"
fi

# Fingerprint login, if fprintd is installed and you have registered a finger.
# An empty password starts the sensor; anything else is checked as a password.
# Failed fingers don't count as wrong passwords, which would lock the account.
pam=/etc/pam.d/sddm
user="${SUDO_USER:-}"
finger=false
if [ -n "$user" ] && [ -e /usr/lib/security/pam_fprintd.so ] &&
  LC_ALL=C timeout 15 fprintd-list "$user" 2>/dev/null | grep -q '^ - #'; then
  finger=true
fi
new="$(mktemp)"
trap 'rm -f "$new"' EXIT
{
  echo '#%PAM-1.0'
  if [ "$finger" = true ]; then
    echo '# Fingerprint (added by the arch-hypr theme installer)'
    echo 'auth        [success=1 default=ignore]    pam_exec.so quiet expose_authtok /usr/bin/grep -qa .'
    echo 'auth        [success=done default=die]    pam_fprintd.so max-tries=3 timeout=10'
  fi
  # The rest of the file, without earlier fingerprint lines
  grep -vE '^#%PAM|^# Fingerprint \(added|^auth.*(pam_fprintd\.so|pam_exec\.so quiet expose_authtok /usr/bin/grep|pam_unix\.so try_first_pass likeauth nullok)' "$pam"
} > "$new"
if ! diff -qB "$pam" "$new" > /dev/null; then
  echo ":: Updating $pam (the original is kept in $pam.bak)"
  [ -e "$pam.bak" ] || cp "$pam" "$pam.bak"
  install -m 644 "$new" "$pam"
fi
printf '[General]\nfingerprint=%s\n' "$finger" > "$theme/theme.conf.user"
chmod 644 "$theme/theme.conf.user"
echo ":: Fingerprint login: $([ "$finger" = true ] && echo on || echo "off (no registered finger found)")"

echo ":: Selecting it in $conf"
install -Dm 644 "$here/sddm.conf.d/theme.conf" "$conf"
others="$(grep -lsE '^[[:space:]]*Current[[:space:]]*=' /etc/sddm.conf /etc/sddm.conf.d/* | grep -vxF "$conf" || true)"
[ -z "$others" ] || printf '!! These files also set a theme and may override it:\n%s\n' "$others"

# Only enable/disable, never stop: stopping the running one would end your session
current="$(basename "$(readlink /etc/systemd/system/display-manager.service || true)")"
enabled="$(systemctl list-unit-files --state=enabled --no-legend \
  {gdm,lightdm,lxdm,lxdm-plymouth,xdm,slim,greetd,ly,plasmalogin,cosmic-greeter,emptty,lemurs}.service 'ly@*.service' \
  | awk '{print $1}' || true)"
for dm in $(printf '%s\n' "$current" "$enabled" | sort -u); do
  [ "$dm" != sddm.service ] || continue
  echo ":: Disabling $dm"
  systemctl disable "$dm"
done

echo ":: Enabling SDDM"
systemctl enable --force sddm.service

echo ":: Done. Reboot to use it."
