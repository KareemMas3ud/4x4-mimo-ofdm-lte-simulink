# 4x4 MIMO-OFDM LTE Downlink Transceiver

![MATLAB](https://img.shields.io/badge/MATLAB-R2026b-0076A8?style=flat-square&logo=mathworks&logoColor=white)
![Simulink](https://img.shields.io/badge/Simulink-Fixed--Step%20Discrete-1E3A8A?style=flat-square)
![MIMO](https://img.shields.io/badge/MIMO-4x4%20TM4%20SpatialMux-0EA5E9?style=flat-square)
![OFDM](https://img.shields.io/badge/OFDM-5%20MHz%20%7C%20512--FFT-0284C7?style=flat-square)
![LTE](https://img.shields.io/badge/3GPP%20LTE-PDSCH%20%7C%20Turbo%201%2F3-0F766E?style=flat-square)

A 5 MHz FDD 4x4 MIMO-OFDM downlink physical-layer transceiver implemented in MATLAB and Simulink (R2026b) following 3GPP LTE PDSCH specifications. The model evaluates QPSK, 16-QAM, and 64-QAM across an AWGN baseline and five 3GPP MIMO fading profiles (Flat Static MIMO, EPA 0 Hz, EPA 5 Hz, EVA 5 Hz, and EVA 70 Hz) over a 0 to 30 dB SNR sweep and a 12.1 dB benchmark compared against Table II of Singh et al. [1].

![4x4 MIMO-OFDM LTE Showcase](docs/assets/4x4-mimo-ofdm-lte-showcase-16x9.png)

---

## System Specifications

All Simulink blocks and the standalone MATLAB verification loop load their configuration from `simulation/mimo_ofdm_params.m`.

| Parameter | Verified Value |
|---|---|
| Channel Bandwidth | 5 MHz (25 PRBs, 300 active subcarriers, 4.50 MHz occupied) |
| Duplex Mode | FDD (1 ms subframes, 14 OFDM symbols/subframe) |
| Waveform & FFT | OFDM, 512-point FFT, 7.68 MHz sampling rate (7,680 samples/subframe), 15 kHz spacing (`Tu = 66.67 us`) |
| Cyclic Prefix | Normal CP: 40 samples (`5.21 us`) on symbols 0 and 7; 36 samples (`4.69 us`) on remaining 12 symbols |
| MIMO Configuration | 4x4 MIMO (`CellRefP = 4`, 4 spatial layers, 2 codewords x 2 layers), TM4 `SpatialMux`, fixed `PMISet = 0` |
| Control & Cell Identity | `CFI = 2`, `NCellID = 10`, `RNTI = 1` |
| Channel Coding | CRC-24A (transport block) + CRC-24B (code blocks when `B > 6,144`), Rate-1/3 LTE Turbo (5 decoding iterations) |
| CRS Channel Estimation | 2D `UserDefined` averaging (`FreqWindow = 15`, `TimeWindow = 9`, `Cubic`, `InterpWinSize = 3`), mean NMSE = `-17.21 dB` |
| MIMO Equalization | Per-RE linear MMSE (`ltePDSCHDecode`) |
| Channel Profiles | AWGN, Flat Static MIMO (0 Hz), EPA 0 Hz (`410 ns`), EPA 5 Hz (`410 ns`), EVA 5 Hz (`2,510 ns`), EVA 70 Hz (`2,510 ns`) |
| Spatial Correlation | `Low`, GMEDS generator (`NTerms = 16`), normalized path gains and transmit antennas |
| Modulation & Peak Rates | QPSK (`I_TBS = 9`, `15.984 Mbps`), 16-QAM (`I_TBS = 15`, `30.528 Mbps`), 64-QAM (`I_TBS = 24`, `61.152 Mbps`) |
| Benchmark & Sweep SNR | `12.1 dB` (200 subframes/config) and `0 to 30 dB` in `2 dB` steps (per-RE per-Rx-antenna convention) |

Normal CP duration (`4.69 us` minimum) exceeds the worst-case EVA maximum excess tap delay (`2.51 us`), eliminating inter-symbol interference across all simulated channels.

**64-QAM Transport Block Size Note:** Singh et al. [1] report `36.1968 Mbps/CW` for 64-QAM (`TBS = 36,696 bits` at `I_TBS = 26`, `CFI = 1`). Under `CFI = 2` with LTE Subframe 0 synchronization overhead (`G0 = 33,792` coded bits), a 36,696-bit transport block pushes the effective code rate above `1.0`, violating the 3GPP TS 36.213 limit of `R_c <= 0.93`. This model uses `I_TBS = 24` (`TBS = 30,576 bits`, `30.576 Mbps/CW`), keeping worst-case `R_c = 0.9091` across all 10 subframes (enforced by an assertion in `mimo_ofdm_params.m`).

---

## Architecture and Signal Flow

```mermaid
flowchart LR
    subgraph TX["Transmitter (eNodeB Physical Layer)"]
        TB["2x Bernoulli TB Gen<br/>CW1 & CW2 (TBS bits)"]
        CRC["2x CRC-24A<br/>(TBS + 24 bits)"]
        TBC["2x TBChannelCoder<br/>Seg · Turbo 1/3 · RM (Gmax)"]
        SYM["PDSCHSymbolGenerator<br/>Scramble · QAM · 4-Layer · PMISet=0"]
        REM["REMapperCRS<br/>300x14x4 Grid + 4-Port CRS"]
        OMOD["OFDMModulatorLTE<br/>512-IFFT + Normal CP (7680x4)"]
        TB --> CRC --> TBC --> SYM --> REM --> OMOD
    end

    subgraph CH["4x4 Channel Stage"]
        FAD["MIMOFadingChannelLTE<br/>6 Profiles · 25-Zero Pad · d=7"]
        AWGN["AWGN Channel<br/>nVar = 2 * N0^2"]
        FAD --> AWGN
    end

    subgraph RX["Receiver (UE Physical Layer)"]
        ODEM["OFDMDemodulatorLTE<br/>CP Remove + 512-FFT (300x14x4)"]
        CEST["ChannelEstimatorCRS<br/>FW=15 · TW=9 · Cubic (H_hat, nVar)"]
        MMSE["PDSCHDecoderMMSE<br/>Per-RE MMSE + Soft LLRs"]
        TBD["2x TBChannelDecoder<br/>RateRec · Turbo 5-iter · Deseg"]
        CRCD["2x CRC-24A Syndrome<br/>Decoded TB + BLER Flag"]
        ODEM --> CEST --> MMSE
        ODEM --> MMSE
        MMSE --> TBD --> CRCD
    end

    subgraph MEAS["Measurements & Diagnostics"]
        M1["Spectrum Analyzer (Ant 1) · Pre/Post-MMSE Scatter"]
        M2["ChannelBERMeter (Pre-FEC) · Coded BER · BLER · Throughput (Mbps)"]
    end

    OMOD --> FAD
    AWGN --> ODEM
    TBC -.-> M2
    MMSE -.-> M1
    MMSE -.-> M2
    CRCD -.-> M2
```

The Simulink model runs in fixed-step discrete mode at one `1 ms` subframe per step (`nS = 0..9`). Because Subframes 0 and 5 carry synchronization signals and have lower bit capacity `G`, codewords are zero-padded to `Gmax` while scalar ports `G1` and `G2` pass active bit lengths so Simulink buses remain fixed-size.

### End-to-End & Top-Level Simulink Diagrams

![End-to-End Physical-Layer Block Diagram](docs/figures/end-to-end-block-diagram.png)

![Top-Level Simulink Model](docs/figures/simulink-system-architecture.png)

### Internal Subsystems & LTE Downlink Resource Grid

| Transmit PDSCH Processing Subsystem | Receive PDSCH Processing Subsystem |
|---|---|
| ![Transmit PDSCH Subsystem](docs/figures/simulink-tx-subsystem.png) | ![Receive PDSCH Subsystem](docs/figures/simulink-rx-subsystem.png) |

![LTE Downlink Resource Grid](docs/figures/lte-resource-grid.png)

---

## Simulation Results and Visual Gallery

### 1. OFDM Power Spectral Density (PSD)

![Welch PSD Across Link Stages](docs/figures/ofdm-spectrum-psd.png)

![Intermediate PSD Across All Six Channels](docs/figures/ofdm-spectrum-channels.png)

- The transmitted OFDM signal forms a flat `4.50 MHz` passband (`300 x 15 kHz`) with an unused DC subcarrier null at `0 MHz` and steep guard-band roll-off to `+/- 3.84 MHz`.
- One-tap AWGN and Flat Static MIMO remain spectrally flat; EPA (`410 ns` delay spread) introduces gentle curvature; 9-tap EVA (`2,510 ns`) produces deep narrow frequency-selective notches. AWGN lifts the out-of-band floor roughly `12 dB` below the passband (`-114.5` vs. `-102.5 dB/Hz`, corresponding to `-45.5` vs. `-33.5 dBm` on the `7.5 kHz` RBW Spectrum Analyzer after the `+68.75 dB` unit offset).

### 2. Constellation Diagrams and MMSE Recovery

![QPSK Constellations at 20 dB](docs/figures/constellation-qpsk-20db.png)

![Post-MMSE Equalized Constellations at 12.1 dB](docs/figures/constellation-equalized-12p1db.png)

- Even over an ideal AWGN identity channel (`H = I4`), raw pre-equalization symbols appear scrambled because the unitary `PMISet = 0` precoder mixes all four spatial layers onto every transmit antenna; per-subcarrier MMSE cleanly unmixes them back into Gray-coded clusters at `20 dB`.
- At the `12.1 dB` benchmark over EPA 5 Hz, equalized QPSK symbols remain largely inside their four quadrants (`13.187 Mbps` after Turbo decoding), while 16-QAM symbols spill across inner decision boundaries and 64-QAM clusters overlap completely (`0.000 Mbps`).

### 3. BER vs. SNR (AWGN Theory Validation and Fading Diversity)

![AWGN BER vs. Closed-Form M-QAM Theory](docs/figures/ber-vs-snr-awgn.png)

![Turbo-Coded BER Across All Six Channels](docs/figures/ber-vs-snr-fading.png)

- Over AWGN, pre-FEC raw BER tracks closed-form `berawgn` curves within `1.0 to 1.2 dB` across QPSK, 16-QAM, and 64-QAM (practical CRS pilot estimation loss versus ideal channel knowledge). Rate-1/3 Turbo coding adds `5 to 6 dB` waterfall gain, reaching `Coded BER = 1e-3` at `4.71 dB` (QPSK), `10.44 dB` (16-QAM), and `20.08 dB` (64-QAM).
- Under Turbo coding, multipath fading profiles (EPA and EVA) outperform Flat Static MIMO at moderate-to-high SNR: QPSK reaches `Coded BER = 1e-3` at `13.23 dB` on EVA 5 Hz versus `21.61 dB` on Flat Static MIMO because frequency diversity allows the Turbo interleaver to recover bits lost in narrow notches from stronger subbands. Raising Doppler to `70 Hz` (`Tc = 6.0 ms` vs. `84.6 ms` at `5 Hz` at `2 GHz`) introduces intra-subframe variation and adds a `1 to 2 dB` tracking penalty for 16-QAM and 64-QAM.

### 4. Effective Throughput and Benchmark Comparison vs. [1]

![Effective Dual-Codeword Throughput vs. SNR](docs/figures/throughput-vs-snr.png)

![12.1 dB Raw BER Benchmark vs. Singh et al.](docs/figures/benchmark-vs-singh-12p1db.png)

- Throughput curves show distinct Adaptive Modulation and Coding (AMC) operating zones in fading: QPSK leads below `14 dB`, 16-QAM leads from `16 to 26 dB` (reaching full `30.53 Mbps` on EVA at `26 dB`), and 64-QAM leads at `28 to 30 dB` on lower-delay-spread fading (`38.83 Mbps` on Flat Static MIMO, `41.58 Mbps` on EPA 5 Hz; full `61.152 Mbps` on AWGN by `22 dB`). On EVA 5 Hz and EVA 70 Hz, 64-QAM stays at `0 Mbps` up to `30 dB` due to its `0.9091` code rate inside deep `2,510 ns` spectral notches.
- Across all 15 fading cases at `12.1 dB` (200 subframes/config), raw BER bands align closely with Table II of Singh et al. [1] (QPSK `4.2 to 5.7%`, 16-QAM `15.4 to 16.9%`, 64-QAM `24.5 to 25.8%`) with tighter CW1/CW2 balance (`0.005 to 0.015`). Independent Simulink and MATLAB loop cross-checks match identically (e.g., `13.666 Mbps` for QPSK over EPA 0 Hz).

| Channel Profile | QPSK 12.1 dB Eff. TP (Mbps) | QPSK 12.1 dB Raw BER (CW1 / CW2) | QPSK Coded BER = 1e-3 | 16-QAM Coded BER = 1e-3 | 64-QAM Coded BER = 1e-3 |
|---|---:|---:|---:|---:|---:|
| AWGN | 15.984 | 2.50e-4 / 2.20e-4 | 4.71 dB | 10.44 dB | 20.08 dB |
| Flat Static MIMO | 12.308 | 0.0418 / 0.0568 | 21.61 dB | > 30 dB | > 30 dB |
| EPA 0 Hz | 13.666 | 0.0429 / 0.0499 | 17.23 dB | 27.67 dB | > 30 dB |
| EPA 5 Hz | 13.187 | 0.0445 / 0.0518 | 17.32 dB | 27.44 dB | > 30 dB |
| EVA 5 Hz | 14.386 | 0.0499 / 0.0542 | 13.23 dB | 22.06 dB | > 30 dB |
| EVA 70 Hz | 13.986 | 0.0494 / 0.0540 | 14.06 dB | 24.86 dB | > 30 dB |

At `12.1 dB` SNR, 16-QAM achieves `30.528 Mbps` error-free over AWGN and `0.000 to 2.595 Mbps` across fading profiles; 64-QAM delivers `0.000 Mbps` at `12.1 dB` and requires higher SNR for error-free block decoding.

---

## Getting Started and Repository Structure

### Requirements
- MATLAB and Simulink (developed and tested on **R2026b**)
- Communications Toolbox
- DSP System Toolbox
- LTE Toolbox

### Run the Simulink Model

```matlab
cd simulation
P = mimo_ofdm_params();
open_system('MIMO_OFDM_4x4_Transceiver')
```

Click **Run** in Simulink. The default call loads `16-QAM`, `EPA 5 Hz`, `SNR = 12.1 dB`, and `2` radio frames (20 subframes, `StopTime = 0.019` s). `PostLoadFcn` adds the model directory to the MATLAB path dynamically, and `InitFcn` auto-loads default `P` if absent from the workspace.

To run any other modulation, channel profile, SNR, or frame count:

```matlab
P = mimo_ofdm_params(modIdx, chanIdx, snrDB, nFrames);
```

- `modIdx`: `1` = QPSK, `2` = 16-QAM, `3` = 64-QAM
- `chanIdx`: `1` = AWGN, `2` = Flat Static MIMO, `3` = EPA 0 Hz, `4` = EPA 5 Hz, `5` = EVA 5 Hz, `6` = EVA 70 Hz

### Run the Standalone MATLAB Cross-Check

```matlab
cd simulation
res = simulate_link_matlab(1, 3, 12.1, 2)
```

### Repository Layout

```text
4x4-mimo-ofdm-lte-simulink/
├── README.md
├── .gitignore
├── simulation/
│   ├── MIMO_OFDM_4x4_Transceiver.slx
│   ├── mimo_ofdm_params.m
│   ├── simulate_link_matlab.m
│   ├── TBChannelCoder.m
│   ├── TBChannelDecoder.m
│   ├── PDSCHSymbolGenerator.m
│   ├── REMapperCRS.m
│   ├── OFDMModulatorLTE.m
│   ├── MIMOFadingChannelLTE.m
│   ├── OFDMDemodulatorLTE.m
│   ├── ChannelEstimatorCRS.m
│   ├── PDSCHDecoderMMSE.m
│   └── ChannelBERMeter.m
└── docs/
    ├── Wireless_Project_Report.pdf
    ├── assets/
    │   └── 4x4-mimo-ofdm-lte-showcase-16x9.png
    └── figures/
        ├── end-to-end-block-diagram.png
        ├── lte-resource-grid.png
        ├── simulink-system-architecture.png
        ├── simulink-tx-subsystem.png
        ├── simulink-rx-subsystem.png
        ├── ofdm-spectrum-psd.png
        ├── ofdm-spectrum-channels.png
        ├── constellation-qpsk-20db.png
        ├── constellation-equalized-12p1db.png
        ├── ber-vs-snr-awgn.png
        ├── ber-vs-snr-fading.png
        ├── throughput-vs-snr.png
        └── benchmark-vs-singh-12p1db.png
```

| File in `simulation/` | Physical-Layer Role |
|---|---|
| `MIMO_OFDM_4x4_Transceiver.slx` | Top-level 4x4 MIMO-OFDM Simulink transceiver with TX/RX subsystems, channel stage, and measurement sinks |
| `mimo_ofdm_params.m` | Central parameter builder defining LTE grid, TBS, `Gsf`/`Gmax`, CRS windows, channel PDP, noise variance, and seeds |
| `simulate_link_matlab.m` | Pure MATLAB loop calling the identical System Objects for fast sweeps and Simulink cross-checking |
| `TBChannelCoder.m` | Code block segmentation (CRC-24B), rate-1/3 Turbo encoding, rate matching to `G`, and zero-padding to `Gmax` |
| `TBChannelDecoder.m` | Rate recovery on valid `1:G` LLRs, 5-iteration Turbo decoding, and code block desegmentation |
| `PDSCHSymbolGenerator.m` | Gold scrambling, Gray QAM symbol mapping, 4-layer mapping, and fixed `PMISet = 0` precoding |
| `REMapperCRS.m` | Maps PDSCH symbols and 4-port Cell-Specific Reference Signals onto the `300x14x4` downlink resource grid |
| `OFDMModulatorLTE.m` | 512-point IFFT and Normal Cyclic Prefix insertion (`7680x4` complex baseband output per subframe) |
| `MIMOFadingChannelLTE.m` | AWGN identity pass-through or 4x4 3GPP fading with per-frame seeding, 25-zero pad, and 7-sample delay trim |
| `OFDMDemodulatorLTE.m` | Cyclic prefix removal and 512-point FFT across all 4 receive antennas |
| `ChannelEstimatorCRS.m` | 2D CRS channel estimation (`FreqWindow = 15`, `TimeWindow = 9`, cubic interpolation) and noise variance estimation |
| `PDSCHDecoderMMSE.m` | PDSCH resource extraction, per-RE MMSE MIMO equalization, soft LLR demapping, and pre/post-EQ scatter taps |
| `ChannelBERMeter.m` | Pre-FEC (raw) channel BER accumulator over the `G` valid coded bits (`soft > 0` indicates bit 1) |

---

## Assumptions and Limitations

- **Ideal Timing Synchronization:** The fading channel stage trims the known 7-sample channel filter delay (`ChannelFilterDelay = 7`) directly instead of performing blind PSS/SSS synchronization or carrier frequency offset estimation.
- **Open-Loop Fixed Precoding:** Transmission uses fixed codebook precoding (`PMISet = 0`) without closed-loop PMI feedback, dynamic AMC switching, or multi-round HARQ retransmissions.

---

## Report, Reference, and Credits

- [Full Technical Report (PDF)](docs/Wireless_Project_Report.pdf)

**Reference:**
[1] H. Singh, G. K. Soni, P. Suryawanshi, and G. Shankar, "Performance Analysis and BER Comparison of OFDM System for 4x4 MIMO Fading Channel in Different Modulation Scheme," in *Proc. 3rd Int. Conf. on Smart Systems and Inventive Technology (ICSSIT)*, 2020, pp. 255-259, doi: 10.1109/ICSSIT48917.2020.9214119.

**Authors:** Kareem Mohammed Abdullah, Rawan Essam, Ahmed Tarek  
**Supervisors:** Dr. Mohammad Abdellatif, Eng. Salma Samy  
Faculty of Engineering, The British University in Egypt (BUE)
