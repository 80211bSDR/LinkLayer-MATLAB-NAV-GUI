function [dfs,nuf] = framePPDU(mac,pad,npl,ft)
% FRAMEPPDU: Builds one 802.11b frame and returns it as spread samples
% Function Arguments:
% mac: MAC bits without FCS: MAC Header, and MSDU for DATA
% pad: Padding bits appended after the FCS
% npl: Number of padding bits counted in the PLCP LENGTH: 0 for DATA and RTS,
%      all of them for ACK and CTS
% ft:  Flag Terminal: If true, specifies to release all System objects
% dfs: Spread samples, filled up with zeros to a whole number of USRP frames
% nuf: Number of USRP frames in this 802.11b frame

% setting global variables
global halfUsrpFrameLength numUsrpBits numPhyHdrBits numFcsBits spreadFactor

% hcg: Handle to 16-bit CRC Generator (PLCP Header) System object
persistent hcg;
% hfg: Handle to 32-bit CRC Generator (FCS) System object
persistent hfg;
if isempty(hcg)
    hcg = comm.CRCGenerator('ChecksumsPerFrame',1,'FinalXOR',1, ...
        'InitialConditions',1,'Polynomial',[16,12,5,0]);
end % END IF ISEMPTY(HCG)
if isempty(hfg)
    hfg = comm.CRCGenerator('ChecksumsPerFrame',1,'FinalXOR',1, ...
        'InitialConditions',1,'Polynomial', ...
        [32,26,23,22,16,12,11,10,8,7,5,4,2,1,0]);
end % END IF ISEMPTY(HFG)

dfs = complex(zeros(halfUsrpFrameLength,1));
nuf = 1;
if (ft)
    release(hcg);
    release(hfg);
    sms(zeros(numUsrpBits,1),ft,numUsrpBits);
else
    % nmb: number of MAC bits: MAC bits, FCS, and padding
    nmb = numel(mac)+numFcsBits+numel(pad);
    % n8b: number of bits in this 802.11b frame
    n8b = numPhyHdrBits+nmb;
    d8b = zeros(n8b,1);
    % SYNC signal in 1st 128 bits
    d8b(001:128) = ones(128,1);
    % PHY SFD & PLCP Header (SIGNAL, SERVICE, LENGTH) in next 48 bits
    d8b(129:144) = [0;0;0;0;0;1;0;1;1;1;0;0;1;1;1;1];
    d8b(145:152) = [0;1;0;1;0;0;0;0];
    d8b(153:160) = zeros(8,1);
    d8b(161:176) = de2bi(numel(mac)+numFcsBits+npl,16)';
    % Append 16-bit CRC to 32-bit PLCP Header: result is 48 bits
    d8b(145:192) = step(hcg,d8b(145:176));
    % Append 32-bit FCS to the MAC bits, then the padding
    % The number of MAC bits differs between packets
    release(hfg);
    d8b(193:n8b) = [step(hfg,mac);pad];
    % Scramble, Modulate, and Spread this 802.11b Frame
    nuf = ceil(n8b/numUsrpBits);
    dfs = complex(zeros(nuf*halfUsrpFrameLength,1));
    dfs(1:n8b*spreadFactor) = sms(d8b,ft,n8b);
end
end % END FUNCTION FRAMEPPDU
