% Test Suite to measure performance of the system

% This code is licensed under the LGPLv3 license. Please feel free to use the code in your research and development works.
% We would appreciate a citation to the paper below when this code is helpful in obtaining results in your future publications.

% Publication for citation:
% R. Subramanian, B. Drozdenko, E. Doyle, R. Ahmed, M. Leeser and K. R. Chowdhury, "High-Level System Design of IEEE 802.11b Standard-Compliant Link Layer for MATLAB-Based SDR," in IEEE Access, vol. 4, pp. 1494-1509, 2016.
% doi: 10.1109/ACCESS.2016.2553671

global l retransmit_counter packets_sent packet_number packet_array numPackets ...
    numPayloadOctets userParams

fix(clock)

% Select which experiment you wish to run.
% Experiment 1: Vary Tx Gain at DTx %
% Experiment 2: Vary Payload Size in the DATA packet %
% Experiment 3: Fix the Payload Size and the Tx Gain %
experimentNumber = 3;
% Count retransmits from packet number rejPkts onward. Packet 1 is left out.
rejPkts = 2;

% guiParams: Values chosen in GUIMain, empty when this script is run directly
guiParams = userParams;
if ~isempty(guiParams)
    % Run once with the values chosen in GUIMain
    experimentNumber = 3;
end

switch(experimentNumber)
    case 1
        % Experiment 1: Vary Tx Gain at DTx %
        txGain_all = [10,15,20,25,30];
        numPayload_all = 2004;
        numRuns = size(txGain_all,2);
    case 2
        % Experiment 2: Vary Payload Size in the DATA packet %
        txGain_all = 30;
        numPayload_all = [500,1004,1500,2004];
        numRuns = size(numPayload_all,2);
    case 3
        % Experiment 3: Fix the Payload Size and the Tx Gain %
        txGain_all = 30;
        numPayload_all = 2004;
        numRuns = 1;
end
if ~isempty(guiParams)
    txGain_all = guiParams.txGain;
    numPayload_all = guiParams.numPayloadOctets;
end

% initialize arrays of data
packetArray_all = cell(1,numRuns);
packet_number_all = zeros(1,numRuns);
packets_sent_all = zeros(1,numRuns);
packetError_all = zeros(1,numRuns);
latency_all = zeros(1,numRuns);
numRetransmits_all = zeros(1,numRuns);

for i = 1:numRuns
    % Values for this run. DTxInitParameters keeps them.
    if isempty(guiParams)
        userParams = struct('rxGain',15);
    else
        userParams = guiParams;
    end
    userParams.txGain = txGain_all(min(i,end));
    userParams.numPayloadOctets = numPayload_all(min(i,end));

    % begin experiment
    start = clock;
    % MAC layer code gets called from within the PHY layer code
    dtxPHYLayer
    stop = clock;

    % calculations
    % Packet Error Rate: retransmits from packet rejPkts onward, divided by all
    % packets sent. Packet 1 is left out to account for 'uhd: U' errors at the start.
    b = max(packet_array(min(rejPkts,end):end)-1,0);
    packetError = sum(b)/packets_sent;
    totaltime = etime(stop,start);
    throughput = l/totaltime;
    latency = totaltime/(packets_sent-sum(packet_array(1:min(rejPkts,end))));
    fprintf(1,'Run %d of %d: Tx Gain %g dB, Payload %d octets, %d packets\n', ...
        i,numRuns,txGain_all(min(i,end)),numPayloadOctets,numPackets);
    fprintf(1,'Packet Error Rate %.3f, Latency %.3f s, Throughput %.0f bits/s, Retransmits %d\n', ...
        packetError,latency,throughput,retransmit_counter);

    % saving to arrays
    packetArray_all{1,i} = packet_array;
    packet_number_all(1,i) = packet_number;
    packets_sent_all(1,i) = packets_sent;
    packetError_all(1,i) = packetError;
    latency_all(1,i) = latency;
    numRetransmits_all(1,i) = retransmit_counter;
    save exp_output.mat i packetArray_all packet_number_all ...
        packets_sent_all packetError_all latency_all numPayload_all txGain_all ...
        numRetransmits_all rejPkts experimentNumber
end
