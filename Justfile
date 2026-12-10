set shell := ["bash", "-euo", "pipefail", "-c"]

default:
    @just --list

switch *args:
    nh os switch . {{args}}

boot *args:
    nh os boot . {{args}}

build *args:
    nh os build . {{args}}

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
