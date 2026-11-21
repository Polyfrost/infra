# Polyfrost infrastructure

This repository contains the code for all of the Polyfrost infrastructure (primarily our VPS,
hosting maven and the such).

## Project setup

Our VPS is managed using NixOS. The entrypoints for NixOS configurations are located at
`nixos/hosts/CONFIGURATION/default.nix`. In addition to base NixOS, we also use `sops-nix` for
secrets provisioning, `nixos-anywhere` and `disko` for VPS setup, and `nixos-facter` for hardware
configuration.

All NixOS configurations are exported via Nix Flake with outputs for nixos-rebuild and colmena.

There are two hosts: `vps` (production) and `vps-staging` (staging). Configuration shared by both lives in `nixos/hosts/common`, and services both
run (caddy, postgres, plus, plus-website) are modules in `nixos/modules/services` that each host
configures with its own instances.

This project also contains a nix-direnv configuration which provides the binaries for packages and
utilities needed to work on this repository. In addition, treefmt-nix is setup for code formatting,
so just use `nix fmt` to format all code.

A `Justfile` is also provided, which can simplify a lot of common tasks, run `just` to have all the
tasks listed.

## Working from macOS

The configuration target is `x86_64-linux`, so there may be a few issues when working on macOS (especially on Apple Silicon).
  Just run:
```bash
just seed-ifd
```

After that everything evaluates locally in ~20s and `just rebuild-vps-remote` builds the closure on
the VPS. Re-run `just seed-ifd` whenever a `website*` input is bumped.

`just seed-ifd` is only needed because the nix daemon runs as root and has no SSH access to the VPS,
so it cannot use it as a regular remote builder. The alternative is the local Linux VM
(`just builder`), which also satisfies the eval-time build but uses a 12GiB VM.
