% SHRINK_SVD  Starter notes for Zain.
% TODO: Write the implementation using the agreed interface.
%
% Suggested interface
%   [estimate, retainedRank] = shrink_svd(matrix, settings)
%
% Use the agreed economy-size dense SVD and shrinkage rule. Record any
% dependence on the noise level and matrix dimensions. Return a matrix
% with the same size and the number of retained singular values.
%
% Check tall, wide, and single-column inputs, plus zero shrinkage and
% the case where all singular values are removed.
