# Raw logs: v0.11.0-ampere.1 on Windows 11 + RTX 3090 (2026-12-24)

Context and conclusions are in [../windows-rtx3090.md](../windows-rtx3090.md). Every run used `basalt-bench --model Qwen4-35B-A3B-NVFP4.basalt -t conv,struct,prose -p 16384 --seed 1 -- --kv int8 --ple-io direct --max-context 32768`. Username paths are replaced with `%USERPROFILE%`.

- `pagefile-test/`: system-managed page file, 2,048 MB after a reboot.
  - `v011*`: v0.11.0-ampere.1 ran first.
  - `v010-control*`: v0.10.0-ampere.2 ran about a minute later.
  - `*-mem.csv`: commit charge, commit limit, available RAM and page-file size, sampled about every 2 s.
  - `env.txt`: page-file mode and memory before the run.
- `speed/`: fixed 32 GB page file, v0.10 then v0.11, back to back.
- `spec0-r3/`: no drafting (`--spec 0`), `-r 3`, fixed 32 GB page file. Order: v0.10 (`v010-a`), v0.11, v0.10 again (`v010-b`). Requested on #72.
