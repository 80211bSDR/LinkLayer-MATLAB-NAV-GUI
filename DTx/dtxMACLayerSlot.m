function st = dtxMACLayerSlot(nrt)
% dtxMACLayerSlot: Wait NAV, DIFS and Random Backoff Slots while performing Energy Detection

% This code is licensed under the LGPLv3 license. Please feel free to use the code in your research and development works.
% We would appreciate a citation to the paper below when this code is helpful in obtaining results in your future publications.

% Publication for citation:
% R. Subramanian, B. Drozdenko, E. Doyle, R. Ahmed, M. Leeser and K. R. Chowdhury, "High-Level System Design of IEEE 802.11b Standard-Compliant Link Layer for MATLAB-Based SDR," in IEEE Access, vol. 4, pp. 1494-1509, 2016.
% doi: 10.1109/ACCESS.2016.2553671

% Function Arguments:
% nrt: Number of ReTransmissions of the current packet so far
% st:  Next DTx State

% One call to trx() defines the slot time
% BEB_Choice: Perform Binary Exponential Backoff (BEB) Or Binary Linear Backoff (BLB)?
%             1: BEB; 0: BLB
% BEB_Slots: Random Backoff Window Size for the first attempt
% DIFS_Slots: # Slot-times the channel must be idle before backoff
% vcsFlag: Flag set to indicate whether channel is reserved using RTS/CTS
% vcs_Slots: # Slot-times the channel is reserved using RTS/CTS
% vcsChoice: User picks either DATA/ACK exchanges or RTS/CTS/DATA/ACK exchanges

% setting global variables
global usrpFrameLength DIFS_Slots BEB_Slots energyThreshold txGain rxGain aip ...
    centerFreqTx centerFreqRx intFactor decFactor vm vcsChoice ...
    BEB_Choice vcs_Slots vcsFlag numMaxRetransmit

% trx: Function Handle to transceive() function for this IP Address
trx = str2func(sprintf('transceive%3d_mex',aip));
% db:  Blank Data: For putting on Transmit Buffer while sensing the channel
db  = complex(zeros(usrpFrameLength,1));

% Virtual Carrier Sensing: stay silent for the NAV duration
if (vcsFlag)
    for i = 1:vcs_Slots
        trx(db,false,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,1);
    end
    if (vm), fprintf('Deferred Medium Access for NAV Duration - Exiting VCS!!\n'); end
    vcsFlag = false;
    vcs_Slots = 0;
end

% k: Random Backoff stage, truncated at numMaxRetransmit
k = min(nrt+1,max(numMaxRetransmit,1));
if (BEB_Choice==1)
    ncw = (BEB_Slots+1)*2^(k-1)-1;
else
    ncw = (BEB_Slots+1)*k-1;
end
% nbs: Number of Backoff Slots left, drawn from the window [0,ncw]
nbs = randi([0,ncw]);

% nid: Number of consecutive IDle slots, counted up to DIFS_Slots
nid = 0;
% fbl: Flag Busy in Last slot
fbl = false;
while (nid<DIFS_Slots || nbs>0)
    % Fetch a USRP frame; 1 Slot worth of samples
    df = trx(db,false,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,1);
    if (sum(abs(df).^2)>energyThreshold)
        % Freeze the backoff until the channel is idle for DIFS again
        if (vm && ~fbl), fprintf('Energy detected in DIFS or Random Backoff state, Backing off!!\n'); end
        fbl = true;
        nid = 0;
    else
        fbl = false;
        if (nid<DIFS_Slots)
            nid = nid+1;
        else
            nbs = nbs-1;
        end
    end
end

if (vcsChoice)
    st = uint8(151); %prm.DTxStateTransmitRTS
else
    st = uint8(121); %prm.DTxStateTransmitHeader
end
end % END FUNCTION DTXMACLAYERSLOT
