function [d2s,f8t] = dtx_2TransmitRTS(ft)
% DTX_2TRANSMITRTS: Returns the next USRP frame of the RTS packet
% Function Arguments:
% ft:  Flag Terminal: If true, specifies to release all System objects
% d2s: Data To Send: To put on Transmit Buffer
% f8t: Flag 802.11b frame Transmitted; wait for CTS

% setting global variables
global halfUsrpFrameLength usrpFrameLength numPhyHdrBits numMpduBits numAckBits ...
    numSuperBits numUsrpBits numCtsSlots numTurnSlots aip

% cuf: Count of USRP Frames sent for this RTS
persistent cuf;
% d8s: Samples of this RTS; nuf: Number of USRP Frames in this RTS
persistent d8s nuf;
% hrt: Handle to Raised Cosine Transmit Filter System object
persistent hrt;
if isempty(cuf),    cuf = 0;        end
if isempty(hrt)
    hrt = comm.RaisedCosineTransmitFilter('FilterSpanInSymbols',8, ...
        'Gain',1,'OutputSamplesPerSymbol',2,'RolloffFactor',0.3, ...
        'Shape','Square root');
end % END IF ISEMPTY(HRT)

d2s = complex(zeros(usrpFrameLength,1));
f8t = false;

if (ft)
    release(hrt);
    framePPDU([],[],0,ft);
    return;
end

if (cuf==0)
    % RTS Duration (16 bits): slots needed after the RTS for the CTS, a
    % full-size DATA, the ACK, and the 3 switches between Rx and Tx
    nds = ceil((numPhyHdrBits+numMpduBits+numSuperBits)/numUsrpBits);
    nas = ceil((numPhyHdrBits+numAckBits+numSuperBits)/numUsrpBits);
    dur = numCtsSlots+nds+nas+3*numTurnSlots;
    % RTS Frame Control (16 bits): Ver 00, Type 01, Subtype 1011, Flags 0's
    FrameControl = [0;0;0;1;1;0;1;1;zeros(8,1)];
    % Address 1 is the DRx (192.168.20.2), Address 2 is this DTx
    mac = [FrameControl;de2bi(dur,16)';addressBits(202);addressBits(aip)];
    [d8s,nuf] = framePPDU(mac,zeros(2*numSuperBits,1),0,ft);
end % IF CUF==0

dss = complex(zeros(halfUsrpFrameLength,1));
dss(1:halfUsrpFrameLength) = d8s(cuf*halfUsrpFrameLength+(1:halfUsrpFrameLength));
d2s(1:usrpFrameLength) = step(hrt,complex(dss));
cuf = cuf+1;
if (cuf>=nuf)
    f8t = true;
    cuf = 0;
end % IF CUF==NUF
end % End Function DTX_2TRANSMITRTS
