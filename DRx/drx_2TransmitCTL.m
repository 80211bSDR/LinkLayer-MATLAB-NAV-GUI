function [d2s,fat,sr] = drx_2TransmitCTL(ft,n8f,sr)
% DRX_2TRANSMITCTL: Returns the next USRP frame of the ACK (states 22X) or
%      the CTS (states 26X)
% Function Arguments:
% ft:  Flag Terminal: If true, specifies to release all System objects
% n8f: Value of the Duration/ID Slot: the Frame number for an ACK, the
%      remaining reserved slots for a CTS
% sr:  DRx State
% d2s: Data To Send: To put on Transmit Buffer
% fat: Flag ACK/CTS Transmitted

% setting global variables
global halfUsrpFrameLength usrpFrameLength numSuperBits addressTx vcsChoice

% cuf: Count of USRP Frames sent for this packet
persistent cuf;
% dfs: Samples of this packet; nuf: Number of USRP Frames in this packet
persistent dfs nuf;
% hrt: Handle to Raised Cosine Transmit Filter System object
persistent hrt;
if isempty(cuf),    cuf = 0;        end
if isempty(hrt)
    hrt = comm.RaisedCosineTransmitFilter('FilterSpanInSymbols',8, ...
        'Gain',1,'OutputSamplesPerSymbol',2,'RolloffFactor',0.3, ...
        'Shape','Square root');
end % END IF ISEMPTY(HRT)

d2s = complex(zeros(usrpFrameLength,1));
fat = false;

if (ft)
    release(hrt);
    framePPDU([],[],0,ft);
    return;
end

% fct: this packet is a CTS
fct = (idivide(sr,uint8(10))==26);
if (cuf==0)
    % Frame Control (16 bits): Ver 00, Type 01, Subtype 1101 for ACK and
    % 1100 for CTS, Flags 1's
    FrameControl = [0;0;0;1;1;1;0;double(~fct);ones(8,1)];
    % Address 1 is the station that sent the DATA or RTS
    address1 = [de2bi(0,32),de2bi(addressTx(1),8),de2bi(addressTx(2),8)]';
    mac = [FrameControl;de2bi(n8f,16)';address1];
    [dfs,nuf] = framePPDU(mac,ones(numSuperBits,1),numSuperBits,ft);
end % IF CUF==0

dss = complex(zeros(halfUsrpFrameLength,1));
dss(1:halfUsrpFrameLength) = dfs(cuf*halfUsrpFrameLength+(1:halfUsrpFrameLength));
d2s(1:usrpFrameLength) = step(hrt,complex(dss));
cuf = cuf+1;
if (cuf>=nuf)
    fat = true;
    cuf = 0;
    if (vcsChoice && ~fct)
        sr = uint8(251); %prm.DRxStateRxSearchPreamble for RTS
    else
        sr = uint8(211); %prm.DRxStateRxSearchPreamble for DATA
    end
end % IF CUF==NUF
end % End Function DRX_2TRANSMITCTL
