% =======================================================
% 4G-LITE OFDM TRANSMITTER (LAPTOP 1) - FINAL
% =======================================================
clear all; close all; clc;

disp('=========================================');
disp('>>> INITIALIZING 4G TRANSMITTER...');
myMessage = input('Enter the text message to broadcast: ', 's'); 

% THE FIX: Inject the packet delimiter!
myMessage = [myMessage, '[EOF]']; 
disp('-----------------------------------------');

msgBits = double(int2bit(int8(myMessage(:)), 8));
msgBits = msgBits(:); 

preambleBits = [1; 1; 1; 1; 1; 0; 0; 1; 1; 0; 1; 0; 1; 0]; 
txBits = [preambleBits; msgBits];

bitsPerOFDM = 106; 
paddingNeeded = mod(-length(txBits), bitsPerOFDM);
txBits = [txBits; zeros(paddingNeeded, 1)];

qpskSymbols = pskmod(txBits, 4, pi/4, 'InputType', 'bit');

figure('Name', 'TX DSP Output', 'Position', [100, 100, 800, 400], 'Color', 'w');
subplot(1,2,1);
plot(real(qpskSymbols), imag(qpskSymbols), 'bo', 'MarkerFaceColor', 'b');
grid on; axis square; axis([-1.5 1.5 -1.5 1.5]);
title('Transmitted QPSK Constellation (Perfect)');
xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');

numActiveSubcarriers = 53;
qpskSymbols = reshape(qpskSymbols, numActiveSubcarriers, []);

numOFDMSymbols = size(qpskSymbols, 2);
ofdmMod = comm.OFDMModulator('FFTLength', 64, 'NumGuardBandCarriers', [6; 5], ... 
                             'CyclicPrefixLength', 16, 'NumSymbols', numOFDMSymbols);         

txWaveform = ofdmMod(qpskSymbols);
txWaveform = txWaveform(:); 

subplot(1,2,2);
plot(real(txWaveform(1:min(300, length(txWaveform)))), 'b', 'LineWidth', 1.2);
title('OFDM Time-Domain Waveform');
xlabel('Time (Samples)'); ylabel('Amplitude');
grid on;
drawnow;

disp('Connecting to SDR...');
tx = sdrtx('Pluto'); 
tx.CenterFrequency = 2.4e9;       
tx.BasebandSampleRate = 1e6;   
tx.Gain = -10;                 

disp('=========================================');
disp('>>> TRANSMITTING 4G SIGNAL CONTINUOUSLY... <<<');
disp('=========================================');

try
    while true
        tx(txWaveform); 
    end
catch
    disp('Transmission Stopped.');
end
release(tx);
