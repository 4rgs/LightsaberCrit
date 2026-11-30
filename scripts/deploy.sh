#!/usr/bin/env bash
set -euo pipefail

addon_name="LightsaberCrit"
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
zip_path="${repo_dir}/${addon_name}.zip"

# Destinations are detected from every WoW flavor installed on this machine.
# Use WOW_ADDONS_DIR for one explicit destination or WOW_ADDONS_DIRS for a
# colon-separated list of destinations.
target_dirs=()

add_target_dir() {
    local candidate="$1"
    local existing

    [[ -d "$candidate" ]] || return 0
    candidate="$(cd "$candidate" && pwd)"

    for existing in "${target_dirs[@]:-}"; do
        [[ "$existing" == "$candidate" ]] && return 0
    done
    target_dirs+=("$candidate")
}

if [[ -n "${WOW_ADDONS_DIRS:-}" ]]; then
    old_ifs="$IFS"
    IFS=:
    read -r -a configured_dirs <<< "$WOW_ADDONS_DIRS"
    IFS="$old_ifs"
    for candidate in "${configured_dirs[@]}"; do
        [[ -n "$candidate" ]] && add_target_dir "$candidate"
    done
elif [[ -n "${WOW_ADDONS_DIR:-}" ]]; then
    add_target_dir "$WOW_ADDONS_DIR"
else
    parent_dir="$(dirname "$repo_dir")"
    if [[ "$(basename "$parent_dir")" == "AddOns" ]]; then
        add_target_dir "$parent_dir"
    fi

    wow_roots=(
        "/Applications/World of Warcraft"
        "$HOME/Applications/World of Warcraft"
        "$HOME/Library/Application Support/Blizzard/World of Warcraft"
    )

    for wow_root in "${wow_roots[@]}"; do
        [[ -d "$wow_root" ]] || continue
        for candidate in "$wow_root"/*/Interface/AddOns; do
            add_target_dir "$candidate"
        done
    done
fi

if [[ "${#target_dirs[@]}" -eq 0 ]]; then
    echo "ERROR: No WoW Interface/AddOns directory was found." >&2
    echo "Set WOW_ADDONS_DIR or WOW_ADDONS_DIRS to one or more AddOns folders." >&2
    exit 1
fi

copy_addon() {
    local target_dir="$1"
    local dest_dir="${target_dir}/${addon_name}"

    mkdir -p "$dest_dir"

    if command -v rsync >/dev/null 2>&1; then
        rsync -a --delete --delete-excluded \
            --exclude ".git" \
            --exclude ".github" \
            --exclude ".husky" \
            --exclude ".pi" \
            --exclude "githooks" \
            --exclude "scripts" \
            --exclude ".DS_Store" \
            --exclude ".gitignore" \
            --exclude "${addon_name}.zip" \
            --exclude ".pkgmeta" \
            --exclude "package.json" \
            --exclude "package-lock.json" \
            --exclude "node_modules" \
            --exclude "dist" \
            --exclude "build" \
            --exclude "$addon_name" \
            "$repo_dir/" "$dest_dir/"
    else
        rm -rf "$dest_dir"
        mkdir -p "$dest_dir"
        cp -a "$repo_dir/." "$dest_dir/"
        rm -rf "$dest_dir/.git" \
            "$dest_dir/.github" \
            "$dest_dir/.husky" \
            "$dest_dir/.pi" \
            "$dest_dir/githooks" \
            "$dest_dir/scripts" \
            "$dest_dir/.DS_Store" \
            "$dest_dir/.gitignore" \
            "$dest_dir/${addon_name}.zip" \
            "$dest_dir/.pkgmeta" \
            "$dest_dir/package.json" \
            "$dest_dir/package-lock.json" \
            "$dest_dir/node_modules" \
            "$dest_dir/dist" \
            "$dest_dir/build" \
            "$dest_dir/$addon_name"
    fi

    echo "Deployed to: $dest_dir"
}

for target_dir in "${target_dirs[@]}"; do
    copy_addon "$target_dir"
done

if ! command -v zip >/dev/null 2>&1; then
    echo "ERROR: zip is not installed; the addon was copied but no ZIP was created." >&2
    exit 1
fi

rm -f "$zip_path"
package_dir="$(mktemp -d)"
trap 'rm -rf "$package_dir"' EXIT
mkdir -p "$package_dir/$addon_name"

if command -v rsync >/dev/null 2>&1; then
    rsync -a --delete \
        --exclude ".git" \
        --exclude ".github" \
        --exclude ".husky" \
        --exclude ".pi" \
        --exclude "githooks" \
        --exclude "scripts" \
        --exclude ".DS_Store" \
        --exclude ".gitignore" \
        --exclude "${addon_name}.zip" \
        --exclude ".pkgmeta" \
        --exclude "package.json" \
        --exclude "package-lock.json" \
        --exclude "node_modules" \
        --exclude "dist" \
        --exclude "build" \
        --exclude "$addon_name" \
        "$repo_dir/" "$package_dir/$addon_name/"
else
    cp -a "$repo_dir/." "$package_dir/$addon_name/"
    rm -rf "$package_dir/$addon_name/.git" \
        "$package_dir/$addon_name/.github" \
        "$package_dir/$addon_name/.husky" \
        "$package_dir/$addon_name/.pi" \
        "$package_dir/$addon_name/githooks" \
        "$package_dir/$addon_name/scripts" \
        "$package_dir/$addon_name/.DS_Store" \
        "$package_dir/$addon_name/.gitignore" \
        "$package_dir/$addon_name/${addon_name}.zip" \
        "$package_dir/$addon_name/.pkgmeta" \
        "$package_dir/$addon_name/package.json" \
        "$package_dir/$addon_name/package-lock.json" \
        "$package_dir/$addon_name/node_modules" \
        "$package_dir/$addon_name/dist" \
        "$package_dir/$addon_name/build" \
        "$package_dir/$addon_name/$addon_name"
fi

(
    cd "$package_dir"
    zip -qr "$zip_path" "$addon_name" \
        -x "$addon_name/.git/*" \
           "$addon_name/.github/*" \
           "$addon_name/.husky/*" \
           "$addon_name/.pi/*" \
           "$addon_name/githooks/*" \
           "$addon_name/scripts/*" \
           "$addon_name/.DS_Store" \
           "$addon_name/.gitignore" \
           "$addon_name/${addon_name}.zip" \
           "$addon_name/.pkgmeta" \
           "$addon_name/package.json" \
           "$addon_name/package-lock.json" \
           "$addon_name/node_modules/*" \
           "$addon_name/dist/*" \
           "$addon_name/build/*"
)

echo "Created zip: $zip_path"
