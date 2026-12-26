function [fpd,ip] = preambleDet(drb)
% PREAMBLEDET: Finds SYNC in Rx Buffer; returns Sync Delay & Updated State
% Function Arguments: 
% fpd: Flag Preamble Detected: If true, move to decode header state
% drb: Data Receive Buffer: 2xUSRP frame len for Preamble Det (2816 samples)
% ip:  Index of Preamble Start (Synchronization Delay+1): Sample# in USRP frame that designates
%      the start of data for this frame; found through Preamble Detection
fpd = logical(false(1));
ip  = uint16(0);

% setting global variables
global usrpFrameLength crosscorr_thresh

% Persistent Data
% fnf: Flag Next Frame: Set true if preamble likely to be contained within
%      the next USRP frame
persistent fnf;
% sss: Synchronization Signal samples, for comparison against post-RCRF data
persistent sss;
% thr: Threshold for Correlation in Preamble Detection
persistent thr;

% Hcorr: Handle to Crosscorrelator
persistent Hcorr;

if isempty(Hcorr)
    Hcorr=dsp.Crosscorrelator('Method','Fastest'); 
end % END IF ISEMPTY(Hcorr)

% Local Data
% xcd: Cross-correlated data
xcd = zeros(3*usrpFrameLength-1,1);
% xcm: Maximum value in cross-correlated data
xcm = double(0.0); %#ok<NASGU>
% xci: Index of maximum lag in cross-correlated data
xci = double(0); %#ok<NASGU>

% Initialize Persistent Data: Only on first call to PREAMBLEDET()
if isempty(fnf),    fnf = logical(false(1));    end
if isempty(sss)
    % sds: Saved Data Structure: Contains Information about Expected Preamble
    sds = coder.load('transceiverData.mat','ss');
    sss = sds.ss;
end
if isempty(thr),    thr = double(crosscorr_thresh);          end

% Phase 1: Coarse complex cross-correlation (CCXC)
xcd(1:3*usrpFrameLength-1) = abs(step(Hcorr,drb,sss));
[xcm,xci] = max(xcd);
xci=xci+usrpFrameLength;
xcm = xcm/(norm(drb,2)*norm(sss,2));
if (fnf || (xcm > thr))
    ip = uint16(xci-(2*usrpFrameLength-1));
    if ((ip+(usrpFrameLength-1))>(2*usrpFrameLength))
        fnf = true;
    elseif (ip>0)
        fnf = false;
        % Set flag to say that Preamble detected, so proceed to next state
        fpd = logical(true(1));
    end % IF SD+SYNCLEN>FRAMELEN
end % IF XCM>THRESH
end % FUNCTION PREAMBLEDET
