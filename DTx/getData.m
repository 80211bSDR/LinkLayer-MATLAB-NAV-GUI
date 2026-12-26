function [ dib, nib ] = getData( choice, l, aip)
%getData Allows for selection and handling of a data
%   Used for selection of data stream to be transmitted via USRP
% choice: 1 for random binary data of length l, 2 for an image
% aip:    Last 3 digits of the IP address of this node
% dib:    Data bits; nib: Number of bits

switch choice

    % Choice 1, random stream of binary of length l
    case 1
        dib = randi([0 1],l,1);

    % Choice 2, binary stream from fixed .jpg
    case 2
        if (aip == 102)
            fn = 'DarthVader_small.jpg';  % fn: File Name
        else
            fn = 'Yoda_small.jpg';
        end
        ii = imread(fn);              % ii: Image
        if (size(ii,3)==3), ii = rgb2gray(ii); end
        dib = im2bi(ii);
end
nib = numel(dib);
end
