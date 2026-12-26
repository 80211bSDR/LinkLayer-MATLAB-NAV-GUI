% Runs drxPHYLayer repeatedly

% This code is licensed under the LGPLv3 license. Please feel free to use the code in your research and development works.
% We would appreciate a citation to the paper below when this code is helpful in obtaining results in your future publications.

% Publication for citation:
% R. Subramanian, B. Drozdenko, E. Doyle, R. Ahmed, M. Leeser and K. R. Chowdhury, "High-Level System Design of IEEE 802.11b Standard-Compliant Link Layer for MATLAB-Based SDR," in IEEE Access, vol. 4, pp. 1494-1509, 2016.
% doi: 10.1109/ACCESS.2016.2553671

% PER and link latency are measured at the DTx for several hundreds of DATA-ACK exchanges
% DRx sends out an ACK upon reception of DATA packet.
% In this context, it is convenient to have the DRx run continuously.
% Also helps deal with time-outs resulting possibly from underflow errors.
% Press Ctrl+C to stop.

global userParams

% guiParams: Values chosen in GUIMain, empty when this script is run directly
guiParams = userParams;

diary('drxDiary.txt')
fix(clock)

while 1
    % DRxInitParameters keeps the chosen values for one run
    userParams = guiParams;
    drxPHYLayer
end
