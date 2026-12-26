function [d2s,f8t,fit] = dtx_2TransmitDATA(frt,ft,skp)
% DTX_2TRANSMITDATA: Returns the next USRP frame of the current DATA packet
% Function Arguments:
% frt: Flag Retransmit: If true, prepare the last 802.11b frame again
% ft:  Flag Terminal: If true, specifies to release all System objects
% skp: Flag Skip: If true, move past the next 802.11b frame without sending it
% d2s: Data To Send: To put on Transmit Buffer
% f8t: Flag 802.11b frame Transmitted; wait for ACK
% fit: Flag Full Image Transmitted; program can exit after last ACK

% setting global variables
global halfUsrpFrameLength usrpFrameLength numPayloadBits choice l numSuperBits ...
    packets_sent packet_array packet_number aip

% c8f: Count of 802.11b Frames prepared
persistent c8f;
% cib: Count of Image Bits prepared
persistent cib;
% cuf: Count of USRP Frames sent for this 802.11b frame
persistent cuf;
% d8s: Samples of this 802.11b frame
persistent d8s;
% dib: Data Image Bits; nib: Number of Image Bits
persistent dib nib;
% hrt: Handle to Raised Cosine Transmit Filter System object
persistent hrt;
% nbb: Number of payload bits in this 802.11b frame
persistent nbb;
% nuf: Number of USRP Frames in this 802.11b frame
persistent nuf;
if isempty(c8f),    c8f = 0;        end
if isempty(cib),    cib = 0;        end
if isempty(cuf),    cuf = 0;        end
if isempty(nbb),    nbb = 0;        end
if isempty(hrt)
    hrt = comm.RaisedCosineTransmitFilter('FilterSpanInSymbols',8, ...
        'Gain',1,'OutputSamplesPerSymbol',2,'RolloffFactor',0.3, ...
        'Shape','Square root');
end % END IF ISEMPTY(HRT)

d2s = complex(zeros(usrpFrameLength,1));
f8t = false;
fit = false;

if (ft)
    release(hrt);
    framePPDU([],[],0,ft);
    return;
end
if isempty(dib)
    [dib,nib] = getData(choice,l,aip);
    nib = double(nib);
end
if (skp)
    nbb = min(nib-cib,numPayloadBits);
    c8f = c8f+1;
    cib = cib+nbb;
    packet_number = packet_number+1;
    packet_array(1,packet_number) = 0;
    fit = (cib>=nib);
    return;
end

% ONLY ON 1ST USRP FRAME IN THIS 802.11B FRAME, prepare PPDU samples
if (cuf==0)
    if (frt)
        cib = cib-nbb;
    else
        c8f = c8f+1;
        packet_number = packet_number+1;
        packet_array(1,packet_number) = 0;
    end
    packets_sent = packets_sent+1;
    packet_array(1,packet_number) = packet_array(1,packet_number)+1;
    nbb = min(nib-cib,numPayloadBits);

    % DATA Frame Control (16 bits): Ver 00, Type 10, Subtype 0000, Flags 0's
    FrameControl = [0;0;1;0;0;0;0;0;zeros(8,1)];
    % DATA Duration/ID Slot (16 bits) holds Frame number in sequence
    % Address 1 is the DRx (192.168.20.2), Address 2 is this DTx
    % Address 3 (48 bits), Sequence Control (16 bits), Address 4 (48 bits): 0's
    mac = [FrameControl;de2bi(c8f,16)';addressBits(202);addressBits(aip); ...
        zeros(112,1);dib(cib+1:cib+nbb)];
    [d8s,nuf] = framePPDU(mac,zeros(numSuperBits,1),0,ft);
    cib = cib+nbb;
end % IF CUF==0

dss = complex(zeros(halfUsrpFrameLength,1));
dss(1:halfUsrpFrameLength) = d8s(cuf*halfUsrpFrameLength+(1:halfUsrpFrameLength));
d2s(1:usrpFrameLength) = step(hrt,complex(dss));
cuf = cuf+1;
if (cuf>=nuf)
    f8t = true;
    fit = (cib>=nib);
    cuf = 0;
end % IF CUF==NUF
end % End Function DTX_2TRANSMITDATA
