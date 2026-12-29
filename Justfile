set shell := ["bash", "-euo", "pipefail", "-c"]

default:
    @just --list

switch *args:
    if command -v nh >/dev/null; then nh os switch . {{args}}; else sudo nixos-rebuild switch --flake . {{args}}; fi

boot *args:
    if command -v nh >/dev/null; then nh os boot . {{args}}; else sudo nixos-rebuild boot --flake . {{args}}; fi

build *args:
    if command -v nh >/dev/null; then nh os build . {{args}}; else nixos-rebuild build --flake . {{args}}; fi

rebuild *args:
    bash ./scripts/rebuild.sh {{args}}

new-host *args:
    bash ./scripts/new-host.sh {{args}}

disko *args:
    bash ./scripts/disko.sh {{args}}

install *args:
    bash ./scripts/install.sh {{args}}

anywhere host target *args="":
    nix run github:nix-community/nixos-anywhere -- {{args}} --flake .#{{host}} {{target}}

secret:
    nix develop .#secret

check:
    nix flake check --no-build

update:
    nix flake update

fmt:
    nix fmt

gc:
    sudo nix-collect-garbage --delete-older-than 30d

repl:
    nix repl .
