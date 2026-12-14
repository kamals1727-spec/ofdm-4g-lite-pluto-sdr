# 4G-Lite OFDM Transceiver on ADALM-Pluto SDR (MATLAB)

A real-time OFDM text link at 2.4 GHz between two ADALM-Pluto software-defined radios, written in MATLAB.
Mini project for **EC23403 – Analog and Baseband Communication**, Department of Electronics Engineering,
Madras Institute of Technology, Anna University (April 2025). Supervisor: Dr. S. Ramprabhu.

## Team and my contribution
Team of 3: Imayan M A, Kamalnath S, Radhakrishnan S.

**My part (Kamalnath S): the receiver side** (`receiver.m`).
<!-- Edit the line above if your split was different. Only claim what you personally did. -->

## What it does
**Transmitter** – text → 8-bit stream + `[EOF]` delimiter → 14-bit preamble → QPSK mapping → 64-point IFFT with 16-sample cyclic prefix → continuous transmission at 2.4 GHz (1 MS/s).

**Receiver** – captures raw samples → sliding cross-correlation against a time-domain reference preamble →
dynamic threshold (peak > 5 × mean correlation) to find the frame start → cyclic-prefix removal and 64-point FFT →
QPSK demodulation → test of four fixed phase rotations (0, π/2, π, 3π/2) → ASCII decode, cut at `[EOF]`.

## Result (as reported in the project report)
Text was decoded correctly over a physical wireless link between two Pluto SDRs.
No bit-error-rate, range or gain sweep was measured, so no numbers are claimed here.

## Limitations (honest notes)
- The phase step is a brute-force search over four fixed rotations. It handles a static phase offset; it is **not** carrier-frequency-offset estimation or tracking.
- No channel estimation or equalisation.
- No BER-vs-gain or BER-vs-distance measurements yet.

## Files
| File | Purpose |
|---|---|
| `transmitter.m` | Builds and continuously transmits the OFDM waveform |
| `receiver.m` | Synchronises, demodulates and decodes the message |
| `images/` | Flowcharts and MATLAB output screenshots from the report |

## Requirements
MATLAB with Communications Toolbox and the *Communications Toolbox Support Package for ADALM-Pluto Radio*, two ADALM-Pluto SDRs.
Run `transmitter.m` on one computer and `receiver.m` on the other.

![Logic flowcharts](images/ofdm-logic-flowcharts.png)
![Receiver output](images/receiver-matlab-output.png)
![Transmitter output](images/transmitter-matlab-output.png)
