function st = dtxMACLayer(nrt)
% dtxMACLayer: Wait DIFS and Random Backoff Time while performing Energy Detection
% DIFS and backoff are timed in seconds. dtxMACLayerSlot times them in slots.
% Function Arguments:
% nrt: Number of ReTransmissions of the current packet so far
% st:  Next DTx State

% setting global variables
global cMin aip vm

% trx: Function Handle to transceive() function for this IP Address
trx = str2func(sprintf('transceive%3d_mex',aip));

% trb: Random Backoff time left; k: Random Backoff Duration Exponent
k   = min(nrt+1,3);
trb = randi(2^k-1)*cMin;

waitDIFS(trx);
t0 = tic;
while (trb>0)
    fbs = channelBusy(trx);
    trb = trb-toc(t0);
    if (fbs)
        % Freeze the backoff until the channel is idle for DIFS again
        if (vm), fprintf('Energy detected in Random Backoff state, Backing off!!\n'); end
        waitDIFS(trx);
    end
    t0 = tic;
end

st = uint8(121); %prm.DTxStateTransmitHeader
end % END FUNCTION DTXMACLAYER

function waitDIFS(trx)
% WAITDIFS: Returns once the channel has been idle for DIFS
global DIFS vm
% fbl: Flag Busy in Last frame
fbl = false;
td  = tic;
while (toc(td)<DIFS)
    if channelBusy(trx)
        if (vm && ~fbl), fprintf('Energy detected in DIFS state, Backing off!!\n'); end
        fbl = true;
        td  = tic;
    else
        fbl = false;
    end
end
end % END FUNCTION WAITDIFS

function fbs = channelBusy(trx)
% CHANNELBUSY: Fetches a USRP frame, listening on the Tx Center Frequency
global usrpFrameLength txGain rxGain centerFreqTx centerFreqRx intFactor decFactor ...
    energyThreshold
% db:  Blank Data: For putting on Transmit Buffer while sensing the channel
db  = complex(zeros(usrpFrameLength,1));
df  = trx(db,false,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,1);
fbs = (sum(abs(df).^2)>energyThreshold);
end % END FUNCTION CHANNELBUSY
