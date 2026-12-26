function varargout = GUIMain(varargin)
% GUIMAIN MATLAB code for GUIMain.fig
%      GUIMAIN, by itself, creates a new GUIMAIN or raises the existing
%      singleton*.
%
%      H = GUIMAIN returns the handle to a new GUIMAIN or the handle to
%      the existing singleton*.
%
%      GUIMAIN('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in GUIMAIN.M with the given input arguments.
%
%      GUIMAIN('Property','Value',...) creates a new GUIMAIN or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before GUIMain_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to GUIMain_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help GUIMain

% Last Modified by GUIDE v2.5 05-Aug-2016 13:50:32

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
    'gui_Singleton',  gui_Singleton, ...
    'gui_OpeningFcn', @GUIMain_OpeningFcn, ...
    'gui_OutputFcn',  @GUIMain_OutputFcn, ...
    'gui_LayoutFcn',  [] , ...
    'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end

if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end
% End initialization code - DO NOT EDIT


% --- Executes just before GUIMain is made visible.
function GUIMain_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to GUIMain (see VARARGIN)
set(handles.phybut,'Units','normalized')
set(handles.macbut,'Units','normalized')
set(handles.uipanel4,'Units','normalized')
set(handles.uipanel6,'Units','normalized')

% Show the PHY parameters first
set(handles.uipanel4, 'Visible', 'on');
set(handles.uipanel6, 'Visible', 'off');
I1 = imread('genesysLogo.png');
axes(handles.axes1);
imshow(I1);
set(handles.macbut, 'BackgroundColor', [0.83 0.83 0.83]);

% The default backoff algorithm is Exponential
set(handles.popupmenu3, 'Value', 2);


% --- Outputs from this function are returned to the command line.
function varargout = GUIMain_OutputFcn(hObject, eventdata, handles)
varargout{1} = hObject;


% --- Executes on button press in pushbutton1 (START).
function pushbutton1_Callback(hObject, eventdata, handles)
% Reads all fields, then runs the selected node with those values.
% An empty field keeps the default value set below or in the init script.
global userParams

% Node: DTx or DRx
isDTx = (get(handles.radiobutton1,'Value')==1);
% dataChoice: 1 to compute performance metrics, 2 to run the image transfer demo
if (get(handles.radiobutton7,'Value')==1)
    dataChoice = 1;
else
    dataChoice = 2;
end

p = struct('numPackets',20,'numPayloadOctets',2004,'crosscorr_thresh',0.3, ...
    'txGain',30,'rxGain',20,'energyThreshold',10);
% Screen log: Yes or No
p.vm = (get(handles.radiobutton3,'Value')==1);
% Packet exchange: DATA/ACK (0) or RTS/CTS/DATA/ACK (1)
p.vcsChoice = (get(handles.radiobutton5,'Value')==0);

% PHY parameters
p = readField(p,'numPackets',handles.edit5);
p = readField(p,'numPayloadOctets',handles.edit6);
p = readField(p,'crosscorr_thresh',handles.edit7);
p = readField(p,'centerFreqTx',handles.edit8);
p = readField(p,'centerFreqRx',handles.edit9);
p = readField(p,'txGain',handles.edit10);
p = readField(p,'rxGain',handles.edit11);
% Timeouts of the DTx. The DRx uses the idle limit in DRxInitParameters.
if (isDTx)
    p.toa = 4000;
    p.to = 8000;
    p = readField(p,'toa',handles.edit12);
    p = readField(p,'to',handles.edit13);
end

% MAC parameters, given in slots
p.macChoice = 1;
items = get(handles.popupmenu3,'String');
% BEB_Choice: 1 for Exponential, 0 for Linear
p.BEB_Choice = double(~strcmp(items{get(handles.popupmenu3,'Value')},'Linear'));
p = readField(p,'DIFS_Slots',handles.edit15);
p = readField(p,'BEB_Slots',handles.edit16);
p = readField(p,'numMaxRetransmit',handles.edit18);

% Run in the folder of the node, and return to the current folder at the end,
% also after an error or Ctrl+C
currentFolder = pwd;
restoreFolder = onCleanup(@() cd(currentFolder)); %#ok<NASGU>
codeFolder = fileparts(mfilename('fullpath'));
if (isDTx)
    cd(fullfile(codeFolder,'DTx'));
else
    cd(fullfile(codeFolder,'DRx'));
end
% The init script of the node reads these values
userParams = p;
if (isDTx && dataChoice==1)
    dtxTestsuite
elseif (isDTx)
    dtxPHYLayerVisual
elseif (dataChoice==1)
    drxTestsuite
else
    drxPHYLayerVisual
end


function p = readField(p,name,hEdit)
% Adds the number typed in an edit box to the struct of parameters
v = str2double(get(hEdit,'String'));
if ~isnan(v)
    p.(name) = v;
end


function whiteBackground(hObject)
% Edit controls usually have a white background on Windows.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% The radio buttons are read in pushbutton1_Callback.
function radiobutton1_CreateFcn(hObject, eventdata, handles)

function radiobutton2_CreateFcn(hObject, eventdata, handles)

function radiobutton3_CreateFcn(hObject, eventdata, handles)

function radiobutton4_CreateFcn(hObject, eventdata, handles)

function radiobutton5_CreateFcn(hObject, eventdata, handles)

function radiobutton6_CreateFcn(hObject, eventdata, handles)

function radiobutton7_CreateFcn(hObject, eventdata, handles)

function radiobutton8_CreateFcn(hObject, eventdata, handles)


% --- #Packets, read in pushbutton1_Callback.
function edit5_Callback(hObject, eventdata, handles)

function edit5_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- #Payload Octets, read in pushbutton1_Callback.
function edit6_Callback(hObject, eventdata, handles)

function edit6_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Sync-Det Threshold, read in pushbutton1_Callback.
function edit7_Callback(hObject, eventdata, handles)

function edit7_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Tx Center Frequency, read in pushbutton1_Callback.
function edit8_Callback(hObject, eventdata, handles)

function edit8_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Rx Center Frequency, read in pushbutton1_Callback.
function edit9_Callback(hObject, eventdata, handles)

function edit9_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Tx Gain, read in pushbutton1_Callback.
function edit10_Callback(hObject, eventdata, handles)

function edit10_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Rx Gain, read in pushbutton1_Callback.
function edit11_Callback(hObject, eventdata, handles)

function edit11_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Timeout Iterations (Ack), read in pushbutton1_Callback.
function edit12_Callback(hObject, eventdata, handles)

function edit12_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Timeout (Exit Code), read in pushbutton1_Callback.
function edit13_Callback(hObject, eventdata, handles)

function edit13_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- DIFS Slots, read in pushbutton1_Callback.
function edit15_Callback(hObject, eventdata, handles)

function edit15_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Random Back-Off Slots, read in pushbutton1_Callback.
function edit16_Callback(hObject, eventdata, handles)

function edit16_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Max. Retransmits, read in pushbutton1_Callback.
function edit18_Callback(hObject, eventdata, handles)

function edit18_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Executes on button press in phybut.
function phybut_Callback(hObject, eventdata, handles)
set(handles.uipanel4, 'Visible', 'on');
set(handles.uipanel6, 'Visible', 'off');
set(handles.macbut, 'BackgroundColor', [0.83 0.83 0.83]);
set(handles.phybut, 'BackgroundColor', [1 1 1]);


% --- Executes on button press in macbut.
function macbut_Callback(hObject, eventdata, handles)
set(handles.uipanel6,'Position',get(handles.uipanel4,'Position'));
set(handles.uipanel4, 'Visible', 'off');
set(handles.uipanel6, 'Visible', 'on');
set(handles.phybut, 'BackgroundColor', [0.83 0.83 0.83]);
set(handles.macbut, 'BackgroundColor', [1 1 1]);


% --- Executes on button press in pushbutton6 (Help).
function pushbutton6_Callback(hObject, eventdata, handles)
open HelpGUI.pdf;


% --- Backoff Algorithm, read in pushbutton1_Callback.
function popupmenu3_Callback(hObject, eventdata, handles)

function popupmenu3_CreateFcn(hObject, eventdata, handles)
whiteBackground(hObject)


% --- Executes during object creation, after setting all properties.
function figure1_CreateFcn(hObject, eventdata, handles)


% --- Executes when figure1 is resized.
function figure1_SizeChangedFcn(hObject, eventdata, handles)
