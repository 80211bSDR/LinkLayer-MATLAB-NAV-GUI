function showData( choice, nib, rib)
%showData Displays received data stream
%   Depending on 'choice,' does nothing or displays the received images
% nib: Number of image bits received from each transmitter
% rib: Image bits received from each transmitter

if (choice~=2), return; end

% Show the first image in figure 102, the second image in figure 103
for k = 1:2
    if nib{k} > 0
        figure(101+k);
        imshow(bi2gim(rib{k},nib{k}));
    end
end
end
