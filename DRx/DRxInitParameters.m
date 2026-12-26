%% 802.11b PHY and MAC Initialization for the Receiver (DRx)
% Edit the default values here. Values chosen in GUIMain replace the defaults
% that are read with getParam().

% setting global variables
global spreadFactor numPayloadBits numMpduBits numUsrpBits numMacHdrBits usrpFrameLength ...
    halfUsrpFrameLength doubleUsrpFrameLength samplingRate crosscorr_thresh choice ...
    numSuperBits numFcsBits numPhyHdrBits numAckBits numCtsBits intFactor ...
    txGain rxGain centerFreqTx centerFreqRx decFactor vm ...
    numPayloadOctets vcsChoice numCtsSlots numTurnSlots to userParams

% choice: 1 for random binary data, 2 for image selection
if isempty(choice), choice = 1; end

% vm: Verbose Mode: Displays additional text describing DRx actions
vm = logical(getParam('vm',choice==1));

%% PHY Parameters
% numPayloadOctets: number of octets for payload per frame, used when the
%      length cannot be read from the PLCP Header
numPayloadOctets = getParam('numPayloadOctets',2012);
% numPayloadBits: number of payload bits
numPayloadBits = 8*numPayloadOctets;

% adcRate: ADC Rate
adcRate = 100e6;
% intFactor: USRP Interpolation Rate
intFactor = getParam('intFactor',500);
% decFactor: Decimation Factor
decFactor = getParam('decFactor',500);
% txGain: Transmitter Gain used in transceive()
txGain = getParam('txGain',25);
% rxGain: Receiver Gain used in transceive()
rxGain = getParam('rxGain',15);
% centerFreqTx: Tx Center Frequency
centerFreqTx = getParam('centerFreqTx',1.284e9);
% centerFreqRx: Rx Center Frequency
centerFreqRx = getParam('centerFreqRx',1.284e9);
% upFactor: RCF Upsampling Factor
upFactor = 2;
% spreadFactor: DSSS Spreading Factor
spreadFactor = 11;

%% Frame Sizes
% numPhyHdrBits: number of bits in PHY Header (128 SYNC + 16 SFD + 48 PLCP)
numPhyHdrBits = 192;
% numFcsBits: number of FCS bits
numFcsBits = 32;
% numUsrpBits: number of 802.11b bits in one USRP frame
numUsrpBits = 64;
% numMacHdrBits: number of bits in the DATA MAC Header: Frame Control,
%      Duration/ID, Address 1, Address 2, Address 3, Sequence Control, Address 4
numMacHdrBits = 16+16+48+48+48+16+48;
% numMpduBits: MAC Hdr+Payload+FCS
numMpduBits = numMacHdrBits+numPayloadBits+numFcsBits;
% numSuperBits: number of padding bits appended after the FCS
numSuperBits = 16;
% numAckBits, numCtsBits: number of bits in the ACK and in the CTS
numAckBits = 112;
numCtsBits = 112;

%% Derived PHY Parameters
% samplingRate: sampling rate = ADC Rate/USRP Interpolation Rate
samplingRate = adcRate/intFactor;
% usrpFrameLength: samples per USRP frame. Each bit is mapped to 22 samples
usrpFrameLength = numUsrpBits*upFactor*spreadFactor;
% halfUsrpFrameLength: usrpFrameLength/2
halfUsrpFrameLength = usrpFrameLength/2;
% doubleUsrpFrameLength: usrpFrameLength*2
doubleUsrpFrameLength = usrpFrameLength*2;

%% MAC Parameters
% vcsChoice: 0 for DATA/ACK exchanges, 1 to also answer RTS with CTS
vcsChoice = logical(getParam('vcsChoice',0));
% numCtsSlots: slots taken by the CTS
numCtsSlots = ceil((numPhyHdrBits+numCtsBits+numSuperBits)/numUsrpBits);
% numTurnSlots: slots allowed for a station to switch between Rx and Tx
numTurnSlots = 4;

%% Detection and Timeouts
% crosscorr_thresh: cross correlation threshold for preamble detection
crosscorr_thresh = getParam('crosscorr_thresh',0.3);
% to:  Timeout: #iterations without activity before the DRx exits
to  = uint32(getParam('to',10000));

% The chosen values apply to this run only
userParams = [];
