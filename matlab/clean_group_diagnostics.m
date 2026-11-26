% CLEAN_GROUP_DIAGNOSTICS  Starter notes for Zain.
% TODO: Write the implementation using the agreed interface.
%
% Suggested interface
%   diagnostics = clean_group_diagnostics(cleanImage, groups, settings)
%
% Extract clean RGB patches at the saved C or D coordinates. Record
% normalized singular spectra and relative best rank-r errors at the
% agreed ranks. Decide how to report all-zero groups. Keep this diagnostic
% outside denoising and method timing.
%
% Check the result on a group with known rank and confirm that C/D
% diagnostic summaries compare the same reference locations.
