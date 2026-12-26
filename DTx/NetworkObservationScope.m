function [ energyThreshold ] = NetworkObservationScope(usrpFrameLength, txGain, rxGain, centerFreqTx, centerFreqRx, intFactor, decFactor, nEnergySamples)
% NETWORKOBSERVATIONSCOPE: Plots the energy on the channel, one value per USRP frame
% Run it on an idle channel to find a value for energyThreshold:
%   DTxInitParameters
%   energyThreshold = NetworkObservationScope(usrpFrameLength,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor)
% Function Arguments:
% nEnergySamples:  Number of USRP frames to observe (default 4e5)
% energyThreshold: 4 times the highest energy, after dropping the 2 largest values

if (nargin<8), nEnergySamples = 4e5; end

% aip: IP Address for USRP attached to this machine as a 3-Digit uint8
%      (valid values for N210's in Lab are 102 and 103)
aip = getipa();
% trx: Function Handle to transceive() function for this IP Address
trx = str2func(sprintf('transceive%3d_mex',aip));
% ft:  Terminal Flag to release System objects
ft  = false;
% db:  Blank Data: For putting on Transmit Buffer while in a Rx Major State
db  = complex(zeros(usrpFrameLength,1));
% swapFreqFlag: 1 to listen on the Tx Center Frequency
swapFreqFlag = 1;

% E: Energy in each USRP frame
E = zeros(1,nEnergySamples);
for i = 1:nEnergySamples
    df = trx(db,ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,swapFreqFlag);
    E(i) = sum(abs(df).^2);
end
save E.mat E

% Release the handles to Tx/Rx system object
trx(db,true,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,swapFreqFlag);

figure(1)
plot(E,'LineWidth',2);
set(gca,'FontSize',12,'FontName','Arial','FontWeight','bold')
xlabel('USRP Frame Number','FontSize',23,'FontName','Arial','FontWeight','bold')
ylabel('Energy in the USRP Frame','FontSize',23,'FontName','Arial','FontWeight','bold')
title(sprintf('Network Observation Scope: N210 at 192.168.10.%d',mod(aip,10)),'FontSize',25,'FontName','Arial','FontWeight','bold')

% Drop the largest values to suppress outliers.
% Pick a threshold that's like 4 times the noise floor
Es = sort(E);
energyThreshold = 4*Es(max(end-2,1));
end % END FUNCTION NETWORKOBSERVATIONSCOPE
