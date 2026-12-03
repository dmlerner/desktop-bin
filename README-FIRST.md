`bin/jabra-batteryd` (a small C++ daemon built against Jabra's proprietary SDK, libjabra) is not
included; `jabra-battery` and `mic-autoselect` read the cache file it writes and degrade
gracefully without it.
