# Basalt-Ampere on Windows 11 with one RTX 3090: setup, page file, results

A tested walkthrough for running **Qwen4-35B-A3B** with the prebuilt `v0.10.0-ampere.2` Windows release on one RTX 3090 (24 GB) with 32 GB of RAM, plus measured speeds against llama.cpp on the same machine.
Nothing in the engine is changed in this fork. This branch adds documentation, two helper scripts (`scripts/windows/`) and a community benchmark row.

## Machine

| | |
|---|---|
| GPU | RTX 3090 24 GB, 350 W, PCIe 4.0 x16 |
| CPU / RAM | i9-13900KF (24 cores), 32 GB DDR5-4800 (68 GB/s measured) |
| OS / driver | Windows 11 Pro, NVIDIA 621.01 (CUDA 13.5) |
| Disk | one NVMe SSD (the n-gram table is read from it with `--ple-io direct`) |

## Setup (about 40 GB download)

1. Download `basalt-v0.10.0-ampere.2-windows-x64.zip` from [the releases](https://github.com/dunkman/Basalt-Ampere/releases), check its SHA-256 against the release page, and unzip it.
2. Copy `cublas64_13.dll` and `cublasLt64_13.dll` from a CUDA 13 runtime into `bin\`. llama.cpp's `cudart-llama-bin-win-cuda-13.x-x64.zip` has them.
3. Install the Python side: `pip install --user uv`, then `uv sync` in the unzipped folder.
4. Download the pack `Qwen4-35B-A3B-NVFP4.basalt` (34.4 GB) from the official Hugging Face repo and check its SHA-256.
5. Run `bin\basalt.exe doctor`. It should list the driver, `RTX 3090 8.6`, cuBLAS, Python and a free port.
6. **Raise the page file** (next section), then reboot.

## The page file: needed on Windows, even with free RAM

On Windows (WDDM) every GPU allocation is charged against the **commit limit**, which is RAM plus page file, as well as pinned host memory. Basalt puts all of Qwen4's experts on the card (the engine log showed 10,240 expert-cache slots), and that is charged to commit too.

With Windows' default system-managed page file (about 1.6 GB here, a 33.3 GB commit limit), the engine stopped before it was ready:

```
basalt: RAM load check: 835 MiB available (OS), 835 MiB on host, 1024 MiB required, 2048 MiB reserve
basalt: error: RAM ran out loading (835 MiB free); the resident copy is only 0 MiB, so something else is holding the memory
```

About 19.6 GB of physical RAM was free the whole time. What ran out was commit, which went from 18.4 to 38.1 GB while the expert cache was allocated. `--ram-reserve-mib 0` does not help.

**Fix:** a fixed 32 GB page file, which takes the commit limit to 63.7 GB. Either run `scripts/windows/set-pagefile.ps1` as administrator, or use System Properties > Advanced > Performance > Virtual memory: untick "Automatically manage", choose C:, set a custom size of 32768 / 32768 MB, click Set, then reboot.
Check it after the reboot: `(Get-CimInstance Win32_OperatingSystem).TotalVirtualMemorySize / 1MB` should be about 64.

The same limit affects llama.cpp: with an MTP head loaded it reached 39 of 39 GB of commit at the default page file.

## Run

```powershell
# from the unzipped release folder
.\bin\basalt.exe serve C:\path\to\Qwen4-35B-A3B-NVFP4.basalt --kv int8 --ple-io direct --max-context 32768 --port 8080
```

Or run `scripts/windows/run-qwen4-3090.ps1 -Pack C:\path\to\Qwen4-35B-A3B-NVFP4.basalt -Basalt C:\path\to\release`. It serves the OpenAI and Anthropic APIs and the web UI at http://127.0.0.1:8080.
`--ple-io direct` reads the pack's n-gram (PLE) table from the SSD instead of holding it in RAM. Leave it on with 32 GB of RAM.

## Results

### Community preset (`basalt-bench --community`)

Row: [`docs/community/runs/qwen4-35b-a3b/192a2422b4be.json`](community/runs/qwen4-35b-a3b/192a2422b4be.json)

The decode figure is token-weighted across the three fixtures, and 7,230 of its 9,404 tokens come from the struct fixture (95% accept). The unweighted mean of the three is 310.

| decode (token-weighted) | conv | struct | prose | prefill 16K | prefill 64K |
|---:|---:|---:|---:|---:|---:|
| **377.8** | 244.0 (65% accept) | 471.5 (95%) | 213.9 (61%) | 7,142 | 6,964 |

### Drafters (`basalt-bench -t conv,struct,prose -p 16384 --seed 1 -- --kv int8 --ple-io direct --max-context 32768`)

| Drafter | conv | struct | prose |
|---|---:|---:|---:|
| DFlash 2 (default) | 258 | 468 | 201 |
| MTP (`--drafter mtp`) | 254 | 438 | 207 |
| none (`--spec 0`) | 142 | 141 | 142 |

### Against llama.cpp on the same prompts

16 SPEED-Bench prompts (8 coding, 8 writing), up to 512 tokens (replies differ in length between engines), temperature 0, thinking off, one request at a time, one pass per engine (llama.cpp first). Each reply is streamed from the server's OpenAI endpoint and decode speed is timed from first to last token, with the same script for both engines. Median tok/s:

| Engine | coding | writing |
|---|---:|---:|
| llama.cpp b13678 release (CUDA 13.5), Q4_K_M + MTP Q4_0 head, n=3 (best combined code + writing setting tested; Q8 n=6 reached 207 on code alone) | 201.7 | 142.5 |
| **Basalt-Ampere v0.10.0-ampere.2**, NVFP4, DFlash 2 | **353.1** (+75%) | **239.6** (+68%) |

The llama.cpp sweep, the scripts and the per-prompt files are in [jaymunshi/strix-halo-specdec](https://github.com/jaymunshi/strix-halo-specdec) under `results/rtx3090_cuda/`.

The quantizations differ (NVFP4 experts vs Q4_K_M), and so does the context (32768 for Basalt vs 16384 for llama.cpp). Not measured: output quality of the NVFP4 pack against llama.cpp's Q4_K_M.

## Credits

Basalt is by jesdga95, the Ada port by KurrynDev13, and the Ampere port by dunkman. This page only documents a Windows run of their prebuilt release.
