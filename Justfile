set shell := ["bash", "-euo", "pipefail", "-c"]

default:
    @just --list

switch *args:
    nh os switch . {{args}}

boot *args:
    nh os boot . {{args}}

build *args:
    nh os build . {{args}}

rebuild:
    bash ./scripts/rebuild.sh

new-host *args:
    bash ./scripts/new-host.sh {{args}}

disko:
    bash ./scripts/disko.sh

install:
    bash ./scripts/install.sh

anywhere host target *args="":
    nix run github:nix-community/nixos-anywhere -- --build-on remote {{args}} --flake .#{{host}} {{target}}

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
