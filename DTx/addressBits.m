function b = addressBits(ip)
% ADDRESSBITS: 48-bit MAC address field for a node
% ip: Last 3 digits of the node's IP address, e.g. 102 for 192.168.10.2
b = [de2bi(0,32),de2bi(floor(double(ip)/10),8),de2bi(mod(double(ip),10),8)]';
end % END FUNCTION ADDRESSBITS
