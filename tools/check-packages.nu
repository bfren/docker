#!/usr/bin/env nu

# Compare the Alpine packages pinned by each image (overlay/tmp/*_BUILD) with the current builds in Alpine's repositories.
#
# Reads the image repositories next to this one, as they are on disk - run ./clone-all.sh --pull first. Changes nothing.
#
# Alpine's package indexes are used rather than pkgs.alpinelinux.org, which has the same data but only as web pages. An
# index holds one build of each package, so any difference from the pin is an update - versions are never compared.
# Only x86_64 is checked: other architectures can be a little behind it.

const REPOSITORIES = ["main" "community"]
const MIRROR = "https://dl-cdn.alpinelinux.org/alpine"

# *_BUILD files that are not Alpine packages
const NOT_ALPINE = ["MARIADB_BUILD"]

# Check every pinned package and return the results as a table
def main [
    --updates   # only show packages that need updating
    --markdown  # print the packages that need updating as a Markdown list - nothing if there are none
] {
    let pins = get_pins
    if ($pins | is-empty) { error make --unspanned {msg: "No pinned packages found - run ./clone-all.sh first."} }

    let indexes = $pins | get alpine | uniq | par-each {|x| {alpine: $x, packages: (get_index $x)} }
    let results = $pins | each {|pin|
        let packages = $indexes | where alpine == $pin.alpine | first | get packages
        let available = $packages | where name == $pin.package | get --optional 0.version | default "not found"
        $pin | insert available $available | insert update ($available != $pin.pinned)
    }

    if $markdown {
        # one line per package, without padding, so a line only changes when its own package does - the workflow relies on it
        $results | where update | each {|x|
            $"- **($x.image)** \(($x.folder)\): `($x.package)` ($x.pinned) → ($x.available) on Alpine ($x.alpine)"
        } | str join "\n"
    } else if $updates {
        $results | where update
    } else {
        $results
    }
}

# Get every pinned Alpine package, with the Alpine version it is installed on
def get_pins []: nothing -> table {
    cd ($env.FILE_PWD | path join ".." "..")
    let root = pwd

    glob "{*,*/*}/overlay/tmp/*_BUILD"
        | sort
        | where ($it | path basename) not-in $NOT_ALPINE
        | each {|file|
            let dir = $file | path dirname | path dirname | path dirname
            let parts = $dir | path relative-to $root | path split
            let pinned = open --raw $file | str trim
            {
                image: ($parts | first)
                folder: ($parts | skip 1 | append "." | first)
                package: (get_package $file $pinned)
                alpine: (get_alpine ($dir | path join "Dockerfile"))
                pinned: $pinned
            }
        }
}

# Get the name of the package a *_BUILD file pins - this must match the image's overlay/tmp/install
def get_package [
    file: string    # path to the *_BUILD file
    pinned: string  # the version in it
]: nothing -> string {
    let version = $pinned | split row "."
    match ($file | path basename) {
        "BIND_BUILD" => "bind"
        "CLAMAV_BUILD" => "clamav-daemon"
        "NGINX_BUILD" => "nginx"
        "NODE_BUILD" => (open --raw ($file | path dirname | path join "NODE_PKG") | str trim)
        "NPM_BUILD" => "npm"
        "PHP_BUILD" => $"php($version.0)($version.1)"
        "POSTGRESQL_BUILD" => $"postgresql($version.0)"
        "REDIS_BUILD" => "redis"
        "SAMBA_BUILD" => "samba"
        "VSFTPD_BUILD" => "vsftpd"
        "WIREGUARD_BUILD" => "wireguard-tools"
        # stop, or a new image would never be checked and nobody would know
        _ => (error make --unspanned {msg: $"Unknown package for ($file) - add it to get_package or NOT_ALPINE."})
    }
}

# Get the Alpine version (e.g. '3.25') from the tag of a Dockerfile's base image - images name it in different ways in
# their own files, but it is in every base image's tag
def get_alpine [
    dockerfile: string  # path to the Dockerfile
]: nothing -> string {
    let versions = open --raw $dockerfile
        | lines
        | parse --regex '^FROM .*:\S*alpine(?<version>\d+\.\d+)'
        | get version
    if ($versions | is-empty) { error make --unspanned {msg: $"No Alpine version found in ($dockerfile)."} }
    $versions | last
}

# Get the name and version of every package available for an Alpine version
def get_index [
    alpine: string  # e.g. '3.25'
]: nothing -> table<name: string, version: string> {
    $REPOSITORIES | par-each {|repository|
        let url = $"($MIRROR)/v($alpine)/($repository)/x86_64/APKINDEX.tar.gz"
        let packages = http get --raw $url
            | ^tar -xzO -f - APKINDEX
            | decode utf-8
            | parse --regex '(?m)^P:(?<name>.+)\nV:(?<version>.+)$'
        if ($packages | is-empty) { error make --unspanned {msg: $"No packages found in ($url)."} }
        $packages
    } | flatten
}
