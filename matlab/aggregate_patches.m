% AGGREGATE_PATCHES  Starter notes for Andrew.
% TODO: Write the implementation using the agreed interface.
%
% Suggested interface
%   [pixelSum, weightSum] = aggregate_patches( ...
%       pixelSum, weightSum, estimatedPatches, patchCoordinates, settings)
%
% Accumulate one group's estimates at their original locations. Each
% column of estimatedPatches is a vectorized RGB patch. Agree with Zain
% on reshape order and weights. The grouped driver normalizes after
% all groups have been accumulated.
%
% Check recovery of unchanged patches and positive final weight at every pixel.
