function [dfl,flg,nrb,rbs,sr] = drx_1Receive(df,ft,sr)
% DRX_1RECEIVE: Receives DATA packets, and RTS packets when vcsChoice is set
% Function Arguments:
% df:  This USRP Data frame, taken from USRP Rx Buffer
% ft:  Flag Terminal: If true, specifies to release all System objects
% sr:  DRx State: XX1 searches for the preamble, XX2 decodes the header, XX3
%      gets the payload. 21X waits for DATA, 25X waits for RTS. Both accept
%      either packet.
% dfl: Flagged Data: value that goes with the flag set in flg
% flg: Flags: 1 preamble found, 2 PLCP Header found, 3 PLCP CRC failed,
%      4 MAC Header found, 5 all payload bits recovered, 6 packet ignored
% nrb: Number of Recovered Bits in rbs
% rbs: Recovered Bits of the DATA packet, from the MAC Header on

% setting global variables
global halfUsrpFrameLength numUsrpBits doubleUsrpFrameLength ...
    numMpduBits numSuperBits addressTx aip vm vcsChoice

% chf: Count Header Frames; cpf: Count Payload Frames
persistent chf cpf;
% dld: Last frame's Decoded bits
persistent dld;
% frq: Flag RTS: the current packet is an RTS
persistent frq;
% hcd: Handle to 16-bit CRC Detector (PLCP Header) System object
persistent hcd;
% hfd: Handle to 32-bit CRC Detector (FCS of the RTS) System object
persistent hfd;
% i1b: Index of 1st Bit of the SFD; i1s: Index of 1st Sample in rb
persistent i1b i1s;
% mbs: MAC Bits of the header
persistent mbs;
% nmb: Number of MAC Bits; npf: Number of Payload Frames
persistent nmb npf;
% rb:  Receive Buffer
persistent rb;
if isempty(chf),    chf = 0;                                        end
if isempty(cpf),    cpf = 0;                                        end
if isempty(dld),    dld = zeros(numUsrpBits,1);                     end
if isempty(frq),    frq = false;                                    end
if isempty(hcd)
    hcd = comm.CRCDetector('ChecksumsPerFrame',1,'FinalXOR',1, ...
        'InitialConditions',1,'Polynomial',[16,12,5,0]);
end % END IF ISEMPTY(HCD)
if isempty(hfd)
    hfd = comm.CRCDetector('ChecksumsPerFrame',1,'FinalXOR',1, ...
        'InitialConditions',1,'Polynomial', ...
        [32,26,23,22,16,12,11,10,8,7,5,4,2,1,0]);
end % END IF ISEMPTY(HFD)
if isempty(i1b),    i1b = numUsrpBits+1;                            end
if isempty(i1s),    i1s = 1;                                        end
if isempty(mbs),    mbs = zeros(3*numUsrpBits,1);                   end
if isempty(nmb),    nmb = numMpduBits+numSuperBits;                 end
if isempty(npf),    npf = 0;                                        end
if isempty(rb),     rb  = complex(zeros(doubleUsrpFrameLength,1));  end

% cas: Constant AGC Step Size; cau: Constant AGC Update Rate
% cef: Constant Frequency Offset Estimation Freq Resolution
cas = 0.5;
cau = double(halfUsrpFrameLength);
cef = 100.0;
dfr = complex(zeros(halfUsrpFrameLength,1));
dfl = 0;
flg = false(1,6);
nrb = 0;
rbs = zeros(2*numUsrpBits,1);

if (ft)
    release(hcd);
    release(hfd);
    rffe(df,ft,cas,cau,cef);
    ddd(dfr,ft);
    return;
end

% ssp: State to Search for the Preamble
ssp = sr-mod(sr,uint8(10))+uint8(1);
frs = false;
% Radio Frequency Front End, then keep the last 4 half frames in rb
dfr(1:halfUsrpFrameLength) = rffe(df,ft,cas,cau,cef);
rb(1:3*halfUsrpFrameLength) = rb((halfUsrpFrameLength+1):doubleUsrpFrameLength);
rb((3*halfUsrpFrameLength+1):doubleUsrpFrameLength) = dfr(1:halfUsrpFrameLength);

if (sr==ssp)
    [flt,ips] = preambleDet(rb);
    if (flt)
        flg(1) = true;
        dfl = double(ips);
        i1s = double(ips)+halfUsrpFrameLength;
        % Decode 1st 64 SYNC bits to set the demodulator and descrambler
        ddd(rb(double(ips)+(0:halfUsrpFrameLength-1)),ft);
        dld = real(ddd(rb(i1s+(0:halfUsrpFrameLength-1)),ft));
        chf = 0;
        cpf = 0;
        sr  = ssp+uint8(1);
    end
    return;
end

dfd = real(ddd(rb(i1s+(0:halfUsrpFrameLength-1)),ft));
dfb = [dld;dfd];
dld = dfd;
if (sr==ssp+uint8(1)) % Decode Header
    chf = chf+1;
    if (chf==1)
        % Find the SFD that ends the SYNC signal
        SFD = [0;0;0;0;0;1;0;1;1;1;0;0;1;1;1;1];
        i1b = numUsrpBits+1;
        if ~isequal(dfb(i1b:(i1b+15)),SFD)
            iab = (i1b-20):(i1b+20);
            cra = zeros(41,1);
            for ib = 1:41
                crm = abs(corrcoef(dfb(iab(ib):(iab(ib)+15)),SFD));
                cra(ib) = crm(2,1);
            end
            [~,imb] = max(cra);
            i1b = iab(imb);
        end
        if (i1b<=numUsrpBits+1)
            flg(2) = true;
            % Get #MAC bits (MAC Hdr+Payload+FCS) from PLCP Header, add the padding
            nmb = bi2de(dfb((i1b+32):(i1b+47)).')+numSuperBits;
            % Check CRC in PLCP Header
            [~,flt] = step(hcd,dfb((i1b+16):(i1b+63)));
            if any(flt)
                % If CRC check fails, use default length
                flg(3) = true;
                nmb = numMpduBits+numSuperBits;
            end
            dfl = nmb;
            % The 1st 4*64 MAC bits are returned while decoding the header
            npf = ceil((nmb-4*numUsrpBits)/numUsrpBits);
        else
            % The SFD ends in the next USRP frame
            chf = 0;
        end
    else
        nbx = (chf-2)*numUsrpBits;
        if (chf<=4)
            mbs(nbx+(1:numUsrpBits)) = dfb(i1b:(i1b+numUsrpBits-1));
        end
        if (chf==2)
            % Frame Control (16 bits)
            fcf = mbs(1:16);
            frq = vcsChoice && isequal(fcf,[0;0;0;1;1;0;1;1;zeros(8,1)]);
            if (frq || isequal(fcf,[0;0;1;0;zeros(12,1)]))
                if (vm)
                    if (frq), pkt = 'RTS'; else pkt = 'DATA'; end
                    fprintf(1,'%s Packet Received!\n',pkt);
                    fprintf(1,'%s Packet''s Frame Control Readout:',pkt);
                    fprintf(1,'%d',fcf);
                    fprintf(1,'\n');
                end
                % Duration/ID: Frame number for DATA, reserved slots for RTS
                flg(4) = true;
                dfl = bi2de(mbs(17:32).');
            else
                flg(6) = true;
                dfl = bi2de(fcf.');
                frs = true;
            end
        elseif (chf==3)
            % addressRx, addressTx: last 2 octets of Address 1 and Address 2
            addressRx = [bi2de(mbs(65:72).'),bi2de(mbs(73:80).')];
            addressTx = [bi2de(mbs(113:120).'),bi2de(mbs(121:128).')];
            if (vm)
                fprintf(1,'To Address: 192.168.%d.%d \n',addressRx);
                fprintf(1,'From Address: 192.168.%d.%d \n',addressTx);
            end
            if (10*addressRx(1)+addressRx(2)~=double(aip))
                if (vm), fprintf('Wrong MAC Address, Resetting to Detect Preamble..\n'); end
                flg(6) = true;
                frs = true;
            elseif ~frq
                % Return the MAC bits held so far
                nrb = 2*numUsrpBits;
                rbs(1:nrb) = mbs(1:nrb);
            end
        elseif (frq)
            % 4th header frame ends the RTS: answer it if the FCS is valid
            [~,flt] = step(hfd,mbs(1:160));
            frs = true;
            if any(flt)
                flg(6) = true;
            else
                flg(5) = true;
                dfl = bi2de(mbs(17:32).');
            end
        else
            nrb = numUsrpBits;
            rbs(1:nrb) = dfb(i1b:(i1b+nrb-1));
            if (chf==5), sr = ssp+uint8(2); end
        end
    end % END IF CHF==#
else % Get Payload
    cpf = cpf+1;
    if (cpf<npf)
        nrb = numUsrpBits;
    else
        % On last payload frame, return the remaining bits
        nrb = min(max(nmb-(3+cpf)*numUsrpBits,1),numUsrpBits);
        flg(5) = true;
        dfl = npf;
        frs = true;
    end
    rbs(1:nrb) = dfb(i1b:(i1b+nrb-1));
end % END IF SR==#

if (frs)
    % Return to the search state, or answer the packet that was received
    if ~flg(5)
        sr = ssp;
    elseif (frq)
        sr = uint8(260); %prm.DRxStateTxCTSSendCTS
    else
        sr = uint8(220); %prm.DRxStateTxACKSendACK
    end
    chf = 0;
    cpf = 0;
    rb(1:doubleUsrpFrameLength) = complex(zeros(doubleUsrpFrameLength,1));
end
end % END FUNCTION DRX_1RECEIVE
