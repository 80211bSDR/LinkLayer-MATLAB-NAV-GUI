function ipa = getipa()
% GETIPA: Last 3 digits of the IP address of the USRP attached to this machine
f = findsdru;
ipa = uint8(str2double(strrep(f(1).IPAddress(end-4:end),'.','')));
end % END FUNCTION GETIPA
