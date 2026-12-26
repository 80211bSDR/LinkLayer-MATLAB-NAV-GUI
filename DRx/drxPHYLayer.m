function evlOut = drxPHYLayer(mode)
% DRXPHYLAYER: Designated Receiver (DRx) state machine
% drxPHYLayer receives random binary data. drxPHYLayerVisual receives images.
% Function Arguments:
% mode:   1 for random binary data (default), 2 for images
% evlOut: Event Log, one row per event: Iteration, Event, Value

% This code is licensed under the LGPLv3 license. Please feel free to use the code in your research and development works.
% We would appreciate a citation to the paper below when this code is helpful in obtaining results in your future publications.

% Publication for citation:
% R. Subramanian, B. Drozdenko, E. Doyle, R. Ahmed, M. Leeser and K. R. Chowdhury, "High-Level System Design of IEEE 802.11b Standard-Compliant Link Layer for MATLAB-Based SDR," in IEEE Access, vol. 4, pp. 1494-1509, 2016.
% doi: 10.1109/ACCESS.2016.2553671

% setting global variables
global aip choice addressTx txGain rxGain centerFreqTx centerFreqRx intFactor ...
    decFactor usrpFrameLength vm vcsChoice numMpduBits numMacHdrBits numFcsBits ...
    numSuperBits numCtsSlots numTurnSlots to

if (nargin<1), mode = 1; end
% choice: 1 for random binary data of length l, 2 for image selection
choice = mode;

% Start with fresh persistent data in the PHY functions
fns = {'ddd','drx_1Receive','drx_2TransmitCTL','framePPDU','preambleDet','rffe','sms'};
clear(fns{:});

DRxInitParameters;

% aip: IP Address for USRP attached to this machine as a 3-Digit uint8
%      (valid value for the receiver N210 in Lab is 202)
aip = getipa();
% db:  Blank Data: For putting on Transmit Buffer while in a Rx Major State
db  = complex(zeros(usrpFrameLength,1));
% cev: Count of EVents
cev = 0;
% cni: Count #No-action Iterations
cni = 0;
% cti: Count Total #Iterations
cti = 0;
% evl: Event Log: Iteration, Event, Value. Events 1-32 are the flags returned
%      by drx_1Receive, 64 FCS failure, 128 full image received, 256 timeout
evl = zeros(65535,3);
% ft:  Terminal Flag to release System objects
ft  = false;
% hfd: Handle to 32-bit CRC Detector (FCS) System object
hfd = comm.CRCDetector('ChecksumsPerFrame',1,'FinalXOR',1, ...
    'InitialConditions',1,'Polynomial', ...
    [32,26,23,22,16,12,11,10,8,7,5,4,2,1,0]);
% ndr: Number of slots reserved by the last RTS
ndr = 0;
% nmb: Number of MAC Bits stored in rms
nmb = 0;
% nsq: Number in SeQuence of the last DATA packet
nsq = 0;
% rms: Recovered MAC bits of this 802.11b frame
rms = zeros(numMpduBits+numSuperBits,1);

% Images are kept for 2 transmitters: 192.168.10.2 and 192.168.10.3
% nib: Number of Image Bits; rib: Recovered Image Bits
nib = {0,0};
rib = {zeros(24,1),zeros(24,1)};
% lsq: Last number in SeQuence stored from each transmitter
lsq = [0,0];
if (choice==2)
    set(figure(102),'Position',[500,500,300,250]);
    set(figure(103),'Position',[500,100,300,250]);
end

% sr:  State for Designated Receiver (DRx): 3 Digits, 1st Dig=2 for DRx
%      2nd Digit is 5 for Rx RTS, 6 for Tx CTS, 1 for Rx DATA, or 2 for Tx ACK
if (vcsChoice)
    sr = uint8(251); %prm.DRxStateRxSearchPreamble for RTS
else
    sr = uint8(211); %prm.DRxStateRxSearchPreamble for DATA
end

% trx: Function Handle to transceive() function for this IP Address
trxName = sprintf('transceive%3d_mex',aip);
clear(trxName);
trx = str2func(trxName);

if (vm), fprintf(1,'Start DTx now.\n'); end

while (cni<to)
    cni = cni+1;
    cti = cti+1;
    % sm: DRx Major State: Most Significant 2 Digits of Full DRx State
    sm = idivide(sr,uint8(10));
    if (sm==21 || sm==25) %prm.DRxStateRxDATA, prm.DRxStateRxRTS
        df = trx(db,ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor);
        [dfl,flg,nrb,rbs,sr] = drx_1Receive(df,ft,sr);
        if any(flg)
            cni = 0; % Reset no-action counter
            cev = min(cev+1,65535);
            evl(cev,:) = [cti,bi2de(double(flg)),dfl];
            if flg(2)
                nmb = 0;
            elseif flg(4)
                nsq = dfl;
            end
        end
        if (nrb>0)
            % Store MAC bits of this 802.11b frame
            rms(nmb+(1:nrb),1) = rbs(1:nrb);
            nmb = nmb+nrb;
        end
        if (sr==uint8(260))
            ndr = dfl;
        elseif (sr==uint8(220))
            % All bits found: check the FCS, then store the payload
            release(hfd);
            [~,ff] = step(hfd,rms(1:nmb-numSuperBits));
            if any(ff)
                cev = min(cev+1,65535);
                evl(cev,:) = [cti,64,nsq];
                if (vm), fprintf(1,'FCS check failed for DATA Packet %d\n',nsq); end
            end
            % ai: Index of the image of the station that sent this packet
            ai = find(10*addressTx(1)+addressTx(2)==[102,103]);
            % A packet that was already stored is only acknowledged again
            if (choice==2 && ~isempty(ai) && lsq(ai)~=nsq)
                lsq(ai) = nsq;
                % The 1st packet starts a new image
                if (nsq==1), nib{ai} = 0; end
                % npb: Number of Payload Bits
                npb = max(nmb-numMacHdrBits-numFcsBits-numSuperBits,0);
                rib{ai}(nib{ai}+(1:npb),1) = rms(numMacHdrBits+(1:npb));
                nib{ai} = nib{ai}+npb;
                % ril: Image length in bits, from the image header
                [~,~,~,ril] = getImageDims(rib{ai}(1:24));
                if (nib{ai}>=double(ril))
                    cev = min(cev+1,65535);
                    evl(cev,:) = [cti,128,nsq];
                    if (vm), fprintf(1,'Image from 192.168.%d.%d received\n',addressTx); end
                end
            end
        end

    elseif (sm==26) %prm.DRxStateTxCTS
        % The CTS reserves the slots left after the CTS itself
        [d2s,fat,sr] = drx_2TransmitCTL(ft,max(ndr-numCtsSlots-numTurnSlots,0),sr);
        trx(complex(d2s),ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor);
        if (fat)
            cni = 0;
            if (vm), fprintf('CTS Packet Transmitted for RTS Packet\n\n'); end
        end

    elseif (sm==22) %prm.DRxStateTxACK
        [d2s,fat,sr] = drx_2TransmitCTL(ft,nsq,sr);
        trx(complex(d2s),ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor);
        if (fat)
            cni = 0;
            if (vm), fprintf('ACK Packet Transmitted for DATA Packet %d\n\n',nsq); end
            showData(choice,nib,rib);
        end
    end % END IF SM==#
end % End While CNI<TO
cev = min(cev+1,65535);
evl(cev,:) = [cti,256,cni];

% Release all System objects and clear persistent data
ft = true;
trx(db,ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor);
drx_1Receive(db,ft,sr);
drx_2TransmitCTL(ft,nsq,sr);
clear(fns{:});
clear(trxName);
if (nargout>0), evlOut = evl(1:cev,:); end
end % END FUNCTION DRXPHYLAYER
