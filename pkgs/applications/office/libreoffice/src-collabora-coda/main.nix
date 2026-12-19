{ fetchgit, ... }:
fetchgit {
  url = "https://github.com/CollaboraOnline/online.mirror";
  rev = "coda-26.04.6.4-1";
  hash = "sha256-bw9HZCgFjI0nt572dfd+jHdUAmgpnuhqQoJE8fX1bTA=";
  fetchSubmodules = false;
}
