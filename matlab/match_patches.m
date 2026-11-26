% MATCH_PATCHES  Starter notes for Andrew.
% TODO: Write the implementation using the agreed interface.
%
% Suggested interface
%   [groups, referenceCoordinates] = match_patches(matchingImage, settings)
%
% Return one coordinate array per reference patch. A suggested format
% is a cell array of K-by-2 arrays, with one [row, column] pair per patch.
% Use 1-based top-left coordinates. Record border, tie, and group-size
% rules. Allow groups smaller than K if the agreed border policy needs it.
%
% Check valid coordinates and repeatable results on a small image with ties.
