function dtxPHYLayer(mode)
% DTXPHYLAYER: Designated Transmitter (DTx) state machine
% dtxPHYLayer sends random binary data. dtxPHYLayerVisual sends an image.
% Function Arguments:
% mode: 1 for random binary data (default), 2 for an image

% This code is licensed under the LGPLv3 license. Please feel free to use the code in your research and development works.
% We would appreciate a citation to the paper below when this code is helpful in obtaining results in your future publications.

% Publication for citation:
% R. Subramanian, B. Drozdenko, E. Doyle, R. Ahmed, M. Leeser and K. R. Chowdhury, "High-Level System Design of IEEE 802.11b Standard-Compliant Link Layer for MATLAB-Based SDR," in IEEE Access, vol. 4, pp. 1494-1509, 2016.
% doi: 10.1109/ACCESS.2016.2553671

% setting global variables
global aip retransmit_counter packets_sent packet_number packet_array choice ...
    txGain rxGain centerFreqTx centerFreqRx intFactor decFactor usrpFrameLength ...
    numPackets vm macChoice numMaxRetransmit to toa

if (nargin<1), mode = 1; end
% choice: 1 for random binary data of length l, 2 for image selection
choice = mode;

% Start with fresh persistent data in the PHY functions
fns = {'ddd','dtx_2TransmitDATA','dtx_2TransmitRTS','dtx_3ReceiveCTL', ...
    'framePPDU','preambleDet','rffe','sms'};
clear(fns{:});
% Give each node its own backoff sequence
rng('shuffle');

% Settings for data
DTxInitParameters;

% Packet counters, read by dtxTestsuite
retransmit_counter = 0;
packets_sent = 0;
packet_number = 0;
packet_array = zeros(1,numPackets);

% aip: IP Address for USRP attached to this machine as a 3-Digit uint8
%      (valid values for N210's in Lab are 102 and 103)
aip = getipa();
% c8f: Count of the Number of 802.11b Packets handled
c8f = 1;
% cai: Count #iterations in which DTx is waiting on the current packet
cai = 0;
% cni: Count #iterations in which DTx is waiting for the current ACK or CTS
cni = 0;
% db:  Blank Data: For putting on Transmit Buffer while in a Rx Major State
db  = complex(zeros(usrpFrameLength,1));
% fds: Flag DATA Sent: the current packet was transmitted at least once
fds = false;
% fe:  Terminal Flag to Signal End-of-Transmission (EOT)
fe  = false;
% fit: Flag Full Image Transmitted; program can exit after last ACK
fit = false;
% frt: Flag Retransmit: On ACK timeout, retransmit last 802.11b frame again
frt = false;
% ft:  Terminal Flag to release System objects
ft  = false;
% nrt: Number of ReTransmissions of the current packet
nrt = 0;
% st:  State for Designated Transmitter (DTx): 3 Digits, 1st Dig=1 for DTx
%      2nd Digit is 1 for Medium Access, 5 for Transmit RTS, 6 for Rx CTS,
%      2 for Transmit DATA, or 3 for Rx ACK
st  = uint8(111); %prm.DTxStateEnergyDetDIFS
% swapFreqFlag: 0 to receive on the Rx Center Frequency
swapFreqFlag = 0;

% trx: Function Handle to transceive() function for this IP Address
trxName = sprintf('transceive%3d_mex',aip);
clear(trxName);
trx = str2func(trxName);

% hms: Handle to the status message shown while an image is sent
hms = [];
if (choice==2)
    if (aip==102), who = 'Darth Vader'; else who = 'Yoda'; end
    hms = showStatus(hms,['Sending Image of ' who '..'],'Three Node Demo:');
end

t0 = tic;
while ~fe
    % smt: DTx Major State: Most Significant 2 Digits of Full DTx State
    smt = idivide(st,uint8(10));
    switch smt
        case 11 %prm.DTxStateEnergyDet
            if (macChoice)
                st = dtxMACLayerSlot(nrt);
            else
                st = dtxMACLayer(nrt);
            end

        case 15 %prm.DTxStateTransmitRTS
            [d2s,f8t] = dtx_2TransmitRTS(ft);
            trx(complex(d2s),ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,swapFreqFlag);
            if (f8t)
                if (vm), fprintf(1,'@%5.2f: 802.11b RTS Packet for DATA #%d Transmitted.\n',toc(t0),c8f); end
                st = uint8(161); %prm.DTxStateRxCTSSearchPLCP
            end

        case 12 %prm.DTxStateTransmitDATA
            [d2s,f8t,fit] = dtx_2TransmitDATA(frt,ft,false);
            trx(complex(d2s),ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,swapFreqFlag);
            frt = false;
            fds = true;
            if (f8t)
                if (vm), fprintf(1,'@%5.2f: 802.11b DATA Packet #%d Transmitted.\n',toc(t0),c8f); end
                hms = showStatus(hms,['802.11b DATA Packet #' num2str(c8f) ' Transmitted'],'Success','transmit.png');
                st = uint8(131); %prm.DTxStateRxACKSearchPLCP
            end

        case {13,16} %prm.DTxStateRxACK, prm.DTxStateRxCTS
            if (smt==13), pkt = 'ACK'; else pkt = 'CTS'; end
            df = trx(db,ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,swapFreqFlag);
            [faf,fnv,st] = dtx_3ReceiveCTL(df,ft,st);
            % fnx: Flag Next: done with this packet
            fnx = false;
            if (faf)
                if (vm), fprintf(1,'@%5.2f: 802.11b %s Packet #%d Received.\n\n',toc(t0),pkt,c8f); end
                cni = 0;
                if (smt==16)
                    st = uint8(121); %prm.DTxStateTransmitHeader
                else
                    hms = showStatus(hms,['802.11b ACK Packet #' num2str(c8f) ' Received'],'Success','success.png');
                    fnx = true;
                end
            elseif (fnv)
                % Another station reserved the channel: defer, then contend again
                cni = 0;
                st  = uint8(111); %prm.DTxStateEnergyDetDIFS
            else
                cai = cai+1;
                cni = cni+1;
                if (cai>=to || (cni>=toa && nrt>=numMaxRetransmit))
                    if (vm), fprintf(1,'@%5.2f: Timeout, No %s Received in %d iterations, Continue transmit next frame...\n',toc(t0),pkt,cai); end
                    % Without a CTS the DATA was not sent: move past it
                    if ~fds, [~,~,fit] = dtx_2TransmitDATA(false,ft,true); end
                    fnx = true;
                elseif (cni>=toa)
                    if (vm), fprintf(1,'@%5.2f: Timeout, No %s Received in %d iterations, Retransmitting #%d...\n\n',toc(t0),pkt,toa,c8f); end
                    hms = showStatus(hms,['No ' pkt ' Received in ' num2str(toa) ' iterations, Retransmitting #' num2str(c8f) '...'],'Timeout','error');
                    cni = 0;
                    nrt = nrt+1;
                    retransmit_counter = retransmit_counter+1;
                    frt = fds;
                    st  = uint8(111); %prm.DTxStateEnergyDetDIFS
                end
            end
            if (fnx)
                % If the last DATA frame is done, no more Tx/Rx is performed
                fe  = fit;
                cai = 0; cni = 0; nrt = 0;
                fds = false; frt = false;
                c8f = c8f+1;
                st  = uint8(111); %prm.DTxStateEnergyDetDIFS
            end
    end % END SWITCH SMT
end % END WHILE ~FE

% Release all System objects and clear persistent data
ft = true;
trx(db,ft,txGain,rxGain,centerFreqTx,centerFreqRx,intFactor,decFactor,swapFreqFlag);
dtx_2TransmitRTS(ft);
dtx_2TransmitDATA(false,ft,false);
dtx_3ReceiveCTL(db,ft,st);
clear(fns{:});
clear(trxName);
end % End Function DTXPHYLAYER

function h = showStatus(h,msg,ttl,icon)
% SHOWSTATUS: Replaces the status message while an image is sent
% icon: 'error', an image file name, or not given
global choice
if (choice~=2), return; end
if ~isempty(h) && ishghandle(h), delete(h); end
if (nargin<4)
    h = msgbox(msg,ttl);
elseif strcmp(icon,'error')
    h = msgbox(msg,ttl,'error');
else
    h = msgbox(msg,ttl,'custom',imread(icon));
end
set(findobj(h,'style','pushbutton'),'Visible','off');
end % END FUNCTION SHOWSTATUS
