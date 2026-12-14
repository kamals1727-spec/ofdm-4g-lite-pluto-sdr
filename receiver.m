% =======================================================
% 4G-LITE RECEIVER (LAPTOP 2) - FINAL CORRECTED (V3)
% =======================================================
clear all; close all; clc;

disp('>>> INITIALIZING SDR RECEIVER...');
try
    rx = sdrrx('Pluto'); 
    rx.CenterFrequency = 2.4e9;
    rx.BasebandSampleRate = 1e6;       
    rx.SamplesPerFrame = 80000; 
    rx.OutputDataType = 'double';
    rx.GainSource = 'AGC Slow Attack'; 
    disp('[OK] Hardware Connected via USB!');
catch ME
    disp('[FATAL ERROR] Could not connect:'); 
    disp(ME.message);
    return;
end

% --- 1. OFDM & PREAMBLE SETUP ---
fftLen = 64;
cpLen = 16;
guardBands = [6; 5];
numPayloadSymbols = 1000;

% We need the demodulator for the payload
ofdmDemod = comm.OFDMDemodulator('FFTLength', fftLen, 'NumGuardBandCarriers', guardBands, ...
                                 'CyclicPrefixLength', cpLen, 'NumSymbols', numPayloadSymbols);

% We need a modulator JUST to generate the time-domain preamble for synchronization
ofdmMod = comm.OFDMModulator('FFTLength', fftLen, 'NumGuardBandCarriers', guardBands, ...
                             'CyclicPrefixLength', cpLen, 'NumSymbols', 1);

preambleBits = [1; 1; 1; 1; 1; 0; 0; 1; 1; 0; 1; 0; 1; 0];
paddedBits = repmat(preambleBits, 8, 1);
paddedBits = paddedBits(1:106); % 53 active subcarriers * 2 bits/symbol = 106 bits
refPreambleSymFreq = pskmod(paddedBits, 4, pi/4, 'InputType', 'bit');

% Generate preamble in the TIME DOMAIN to search the raw airwaves
refPreambleTime = ofdmMod(refPreambleSymFreq); 
preambleLength = length(refPreambleTime);

% --- 2. UI SETUP ---
fig = figure('Name', 'RX DSP Output', 'Position', [100, 100, 800, 400], 'Color', 'w');
ax1 = subplot(1,2,1); title(ax1, 'Synchronized Constellation');
xlabel(ax1, 'In-Phase'); ylabel(ax1, 'Quadrature'); grid(ax1, 'on'); axis(ax1, 'square'); axis(ax1, [-2 2 -2 2]); hold(ax1, 'on');
constPlot = scatter(ax1, 0, 0, 10, 'r', 'filled'); 

ax2 = subplot(1,2,2); title(ax2, 'Time-Domain Sync Peak');
xlabel(ax2, 'Sample Index'); ylabel(ax2, 'Magnitude'); grid(ax2, 'on'); hold(ax2, 'on');
corrPlot = plot(ax2, 0, 0, 'g', 'LineWidth', 1.5);

disp('=========================================');
disp('>>> LISTENING FOR 4G SIGNAL... <<<');
disp('=========================================');

% --- 3. MAIN RECEIVER LOOP ---
loopCount = 0;
while true
    try
        loopCount = loopCount + 1;
        rxWaveform = rx();
        if length(rxWaveform) < 80000; continue; end
        rxWaveform = rxWaveform(1:80000);

        % --- STEP A: TIME DOMAIN SYNCHRONIZATION ---
        % Search for the preamble in the raw incoming waveform
        [xcorrMag, lags] = xcorr(rxWaveform, refPreambleTime);
        xcorrMag = abs(xcorrMag);
        
        set(corrPlot, 'XData', lags, 'YData', xcorrMag);
        drawnow limitrate; 

        [maxPeak, peakIdx] = max(xcorrMag);
        meanEnergy = mean(xcorrMag);
        
        % Dynamic threshold
        if maxPeak > (5 * meanEnergy) && maxPeak > 0.1 
            
            startIdx = lags(peakIdx) + preambleLength + 1;
            
            if startIdx > 0 && startIdx < length(rxWaveform)
                
                % Extract the exact payload size
                expectedLen = numPayloadSymbols * (fftLen + cpLen);
                endIdx = min(startIdx + expectedLen - 1, length(rxWaveform)); 
                syncWaveform = rxWaveform(startIdx:endIdx);
                
                % Zero-pad if the frame was cut off
                if length(syncWaveform) < expectedLen
                    syncWaveform = [syncWaveform; zeros(expectedLen - length(syncWaveform), 1)];
                end

                % --- STEP B: OFDM DEMODULATION ---
                % Now perfectly aligned, we demodulate
                rxSymbols2D = ofdmDemod(syncWaveform);
                rxSymbols = rxSymbols2D(:); 
                
                set(constPlot, 'XData', real(rxSymbols(1:10:end)), 'YData', imag(rxSymbols(1:10:end)));

                % --- STEP C: PHASE CORRECTION & DECODE ---
                for phaseShift = [0, pi/2, pi, 3*pi/2]
                    rotatedSymbols = rxSymbols * exp(1i * phaseShift);
                    rxBits = pskdemod(rotatedSymbols, 4, pi/4, 'OutputType', 'bit');
                    
                    rxBits = rxBits(1:floor(length(rxBits)/8)*8);
                    chars = char(bit2int(reshape(rxBits, 8, []), 8));
                    chars = chars(:)'; 
                    
                    % --- THE MAGIC DELIMITER FILTER ---
                    eofIdx = strfind(chars, '[EOF]');
                    if ~isempty(eofIdx)
                        cleanMsg = chars(1:eofIdx(1)-1);
                        disp('=========================================');
                        disp('[SUCCESS] PERFECT DECODE:');
                        
                        % Prints the text vertically
                        disp(cleanMsg(:)); 
                        
                        disp('=========================================');
                        pause(1.5); 
                        break; 
                    end
                end
            end
        end
    catch ME
        % Prints errors instead of silently freezing
        disp(['[LOOP ERROR] ', ME.message]);
    end
end
