%% 802.11b PHY and MAC Initialization for the Transmitter (DTx)
% Edit the default values here. Values chosen in GUIMain or in a test suite
% replace the defaults that are read with getParam().

% setting global variables
global spreadFactor numPayloadBits numMpduBits numUsrpBits numMacHdrBits usrpFrameLength ...
    halfUsrpFrameLength doubleUsrpFrameLength samplingRate crosscorr_thresh choice l ...
    numSuperBits numFcsBits numPhyHdrBits numAckBits numCtsBits DIFS cMin energyThreshold ...
    intFactor txGain rxGain centerFreqTx centerFreqRx decFactor numPackets vm ...
    numPayloadOctets vcsChoice macChoice DIFS_Slots BEB_Slots BEB_Choice numMaxRetransmit ...
    vcsFlag vcs_Slots numCtsSlots numTurnSlots slotTime to toa userParams

% choice: 1 for random binary data of length l, 2 for image selection
if isempty(choice), choice = 1; end

% vm:  Verbose Mode: Displays additional text describing DTx actions
vm = logical(getParam('vm',choice==1));

%% PHY Parameters
% numPackets: number of desired packets, if choice 1
numPackets = getParam('numPackets',5);
% numPayloadOctets: number of octets for payload per frame
numPayloadOctets = getParam('numPayloadOctets',2012);
% numPayloadBits: number of payload bits
numPayloadBits = 8*numPayloadOctets;
% l: length of binary data, if choice 1
l = numPayloadBits*numPackets;

% adcRate: ADC Rate
adcRate = 100e6;
% intFactor: USRP Interpolation Rate
intFactor = getParam('intFactor',500);
% decFactor: Decimation Factor
decFactor = getParam('decFactor',500);
% txGain: Transmitter Gain used in transceive()
txGain = getParam('txGain',30);
% rxGain: Receiver Gain used in transceive()
rxGain = getParam('rxGain',20);
% centerFreqTx: Tx Center Frequency
centerFreqTx = getParam('centerFreqTx',1.284e9);
% centerFreqRx: Rx Center Frequency
centerFreqRx = getParam('centerFreqRx',1.284e9);
% swapFreqFlag: 1 to listen on the Tx Center Frequency, 0 to listen on the Rx
%      Center Frequency
swapFreqFlag = 0;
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
% vcsChoice: 0 for DATA/ACK exchanges, 1 for RTS/CTS/DATA/ACK exchanges
vcsChoice = logical(getParam('vcsChoice',0));
% macChoice: 0 for the medium access timed in seconds (dtxMACLayer), 1 for the
%      medium access timed in slots (dtxMACLayerSlot). RTS/CTS uses slots.
macChoice = logical(getParam('macChoice',0)) || vcsChoice;
% energyThreshold: Energy in one USRP frame above which the channel is busy.
%      NetworkObservationScope measures a value for the current setup.
energyThreshold = getParam('energyThreshold',5);

% Medium access timed in seconds
% DIFS: time in seconds the channel must be idle before backoff
DIFS = 0.75;
% cMin: backoff time unit in seconds
cMin = 0.5;

% Medium access timed in slots
% slotTime: duration of one slot (one USRP frame) in seconds
slotTime = usrpFrameLength/samplingRate;
% DIFS_Slots: slots the channel must be idle before backoff
DIFS_Slots = getParam('DIFS_Slots',3);
% BEB_Choice: 1 for Binary Exponential Backoff (BEB), 0 for linear backoff
BEB_Choice = getParam('BEB_Choice',1);
% BEB_Slots: Random Backoff window for the first attempt, in slots
if BEB_Choice == 1
    BEB_Slots = getParam('BEB_Slots',31);
else
    BEB_Slots = getParam('BEB_Slots',50);
end
% numMaxRetransmit: Maximum number of times the DTx retransmits a packet
numMaxRetransmit = getParam('numMaxRetransmit',3);

% Virtual carrier sensing
% vcsFlag: Set when another station has reserved the channel using RTS/CTS
vcsFlag = false;
% vcs_Slots: Network Allocation Vector (NAV): slots the channel is reserved
vcs_Slots = 0;
% numCtsSlots: slots taken by the CTS
numCtsSlots = ceil((numPhyHdrBits+numCtsBits+numSuperBits)/numUsrpBits);
% numTurnSlots: slots allowed for a station to switch between Rx and Tx
numTurnSlots = 4;

%% Detection and Timeouts
% crosscorr_thresh: cross correlation threshold for preamble detection
crosscorr_thresh = getParam('crosscorr_thresh',0.2);
% to:  Timeout: #iterations to wait on one packet before moving to the next
to  = uint32(getParam('to',9000));
% toa: Timeout ACK: #iterations to wait for an ACK or a CTS before resending
toa = uint32(getParam('toa',3000));

% The chosen values apply to this run only
userParams = [];
