function [faf,fnv,st] = dtx_3ReceiveCTL(df,ft,st)
% DTX_3RECEIVECTL: Receives the ACK (states 13X) or the CTS (states 16X)
% Function Arguments:
% df:  This USRP Data frame, taken from USRP Rx Buffer
% ft:  Flag Terminal: If true, specifies to release all System objects
% st:  DTx State: XX1 searches for the preamble, XX2 decodes the header
% faf: Flag ACK/CTS Found: the expected packet, addressed to this DTx, arrived
% fnv: Flag NAV: an RTS or CTS of another station reserved the channel

% setting global variables
global halfUsrpFrameLength numUsrpBits doubleUsrpFrameLength aip vm

% chf: Count Header Frames
persistent chf;
% csf: Count of USRP frames searched for the SFD
persistent csf;
% dld: Last frame's Decoded bits
persistent dld;
% hfd: Handle to 32-bit CRC Detector (FCS) System object
persistent hfd;
% i1b: Index of 1st Bit of the SFD; i1s: Index of 1st Sample in rb
persistent i1b i1s;
% mbs: MAC Bits
persistent mbs;
% rb:  Receive Buffer
persistent rb;
if isempty(chf),    chf = 0;                                        end
if isempty(csf),    csf = 0;                                        end
if isempty(dld),    dld = zeros(numUsrpBits,1);                     end
if isempty(hfd)
    hfd = comm.CRCDetector('ChecksumsPerFrame',1,'FinalXOR',1, ...
        'InitialConditions',1,'Polynomial', ...
        [32,26,23,22,16,12,11,10,8,7,5,4,2,1,0]);
end % END IF ISEMPTY(HFD)
if isempty(i1b),    i1b = numUsrpBits+1;                            end
if isempty(i1s),    i1s = 1;                                        end
if isempty(mbs),    mbs = zeros(3*numUsrpBits,1);                   end
if isempty(rb),     rb  = complex(zeros(doubleUsrpFrameLength,1));  end

% cas: Constant AGC Step Size; cau: Constant AGC Update Rate
% cef: Constant Frequency Offset Estimation Freq Resolution
cas = 0.5;
cau = double(halfUsrpFrameLength);
cef = 100.0;
dfr = complex(zeros(halfUsrpFrameLength,1));
faf = false;
fnv = false;
% Frame Control (16 bits): Ver 00, Type 01, Subtype, Flags
fcACK = [0;0;0;1;1;1;0;1;ones(8,1)];
fcCTS = [0;0;0;1;1;1;0;0;ones(8,1)];
fcRTS = [0;0;0;1;1;0;1;1;zeros(8,1)];

if (ft)
    release(hfd);
    rffe(df,ft,cas,cau,cef);
    ddd(dfr,ft);
    return;
end

% ssp: State to Search for the Preamble; fct: waiting for a CTS
ssp = st-mod(st,uint8(10))+uint8(1);
fct = (ssp==uint8(161));
frs = false;
% Radio Frequency Front End, then keep the last 4 half frames in rb
dfr(1:halfUsrpFrameLength) = rffe(df,ft,cas,cau,cef);
rb(1:3*halfUsrpFrameLength) = rb((halfUsrpFrameLength+1):doubleUsrpFrameLength);
rb((3*halfUsrpFrameLength+1):doubleUsrpFrameLength) = dfr(1:halfUsrpFrameLength);

if (st==ssp)
    [flt,ips] = preambleDet(rb);
    if (flt)
        if (vm), fprintf('Preamble Detected!\n'); end
        i1s = double(ips)+halfUsrpFrameLength;
        % Decode 1st 64 SYNC bits to set the demodulator and descrambler
        ddd(rb(double(ips)+(0:halfUsrpFrameLength-1)),ft);
        dld = real(ddd(rb(i1s+(0:halfUsrpFrameLength-1)),ft));
        chf = 0;
        csf = 0;
        st  = ssp+uint8(1);
    end
    return;
end

dfd = real(ddd(rb(i1s+(0:halfUsrpFrameLength-1)),ft));
dfb = [dld;dfd];
dld = dfd;
if (chf==0)
    % Find the SFD that ends the SYNC signal
    SFD = [0;0;0;0;0;1;0;1;1;1;0;0;1;1;1;1];
    for ib = [numUsrpBits+1,1:numUsrpBits]
        if isequal(dfb(ib:ib+15),SFD)
            i1b = ib;
            chf = 1;
            break;
        end
    end
    csf = csf+1;
    if (chf==0 && csf>3), frs = true; end
else
    chf = chf+1;
    mbs((chf-2)*numUsrpBits+(1:numUsrpBits)) = dfb(i1b:(i1b+numUsrpBits-1));
end

if (chf==2)
    fexp = (fct && isequal(mbs(1:16),fcCTS)) || (~fct && isequal(mbs(1:16),fcACK));
    if ~(fexp || (fct && isequal(mbs(1:16),fcRTS)))
        if (vm), fprintf('Returning To Detect Preamble..\n'); end
        frs = true;
    end
elseif (chf==3)
    % Address 1: the station this packet is for
    addressTx = 10*bi2de(mbs(65:72).')+bi2de(mbs(73:80).');
    if isequal(mbs(1:16),fcRTS)
        % Address 2 and the FCS of the RTS are in the next USRP frame
    elseif (addressTx==double(aip))
        faf = true;
        frs = true;
    elseif (fct)
        fnv = checkNAV(hfd,mbs(1:112));
        frs = true;
    else
        if (vm), fprintf('Wrong MAC Address, Resetting to Detect Preamble..\n'); end
        frs = true;
    end
elseif (chf==4)
    fnv = checkNAV(hfd,mbs(1:160));
    frs = true;
end % END IF CHF==#

if (frs)
    chf = 0;
    st  = ssp;
    rb(1:doubleUsrpFrameLength) = complex(zeros(doubleUsrpFrameLength,1));
end

end % END FUNCTION DTX_3RECEIVECTL

function fok = checkNAV(hfd,mpdu)
% CHECKNAV: Sets the NAV from the Duration of a packet with a valid FCS
global vm vcsFlag vcs_Slots
release(hfd);
[~,flt] = step(hfd,mpdu);
fok = ~any(flt);
if (fok)
    vcsFlag = true;
    vcs_Slots = bi2de(mpdu(17:32).');
    if (vm), fprintf('Channel reserved by another station for %d slots\n',vcs_Slots); end
end
end % END FUNCTION CHECKNAV
