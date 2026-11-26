% GROUPED_SVD  Starter notes for Joint.
% TODO: Write the implementation using the agreed interface.
%
% Suggested interface
%   [estimate, groups, timings] = grouped_svd(noisyImage, matchingImage, settings)
%
% Use this path for C and D. Match using matchingImage, then extract the
% selected RGB patches from noisyImage. Send each group to shrink_svd,
% aggregate patch estimates, and normalize by the accumulated weights.
% Return groups in reference order and record the matching, group
% assembly, SVD/shrinkage, and reconstruction time.
%
% Check agreement when C and D receive the same matching image. Check
% that patches are still extracted from noisyImage when the guide differs.
