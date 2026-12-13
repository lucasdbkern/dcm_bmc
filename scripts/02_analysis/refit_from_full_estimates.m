function T = refit_from_full_estimates(caseName, subjects, Nmax)
%=========================================================================
% Refit the full and the fully pruned model from the archived full-model
% estimates with the same iteration budget, and compare the resulting free
% energy difference with BMR computed from the continued full fit.
%
%   T = refit_from_full_estimates('bmc')
%   T = refit_from_full_estimates('bmr', [1 2 6], 128)
%
% Inputs
%   caseName : 'bmc' (Model 2 fitted to Model 3 data, A1<->STG pruned) or
%              'bmr' (Model 1 fitted to Model 2 data, rSTG<->rIFG pruned)
%   subjects : subject indices. Default: the distinct subjects only
%              (4, 5 and 9-14 duplicate 1-3 and 6-8 in subject_folder);
%              in the BMR failure case 3 and 16 are also dropped because
%              their archived full fits are stuck (F ~ 950).
%   Nmax     : extra VL iterations for every fit (default 128). The
%              archived fits stopped at the SPM default of 64.
%
% Both refits start from the archived full-model estimates; in the pruned
% refit the pruned B parameters start at their prior mean. Results are
% written to results/refit_from_full/ (one posterior file per subject and
% a summary CSV per case).
%=========================================================================

%--------------------------- defaults & checks ---------------------------%
if nargin < 2 || isempty(subjects)
    subjects = [1 2 3 6 7 8 15:20];
    if strcmp(caseName,'bmr'), subjects = setdiff(subjects,[3 16]); end
end
if nargin < 3 || isempty(Nmax), Nmax = 128; end

spm('defaults','eeg');
repo   = fileparts(fileparts(fileparts(mfilename('fullpath'))));
S      = load(fullfile(repo,'results', ...
         sprintf('DCMs_multi_subject_final_fine_pruning_%s_fail.mat',caseName)),'DCMs_multi');
outdir = fullfile(repo,'results','refit_from_full');
if ~exist(outdir,'dir'), mkdir(outdir); end

%--------------------------- subject loop ---------------------------------%
rows = [];
for s = subjects(:)'
    full_dcm   = S.DCMs_multi{s,1};      % full model
    pruned_dcm = S.DCMs_multi{s,end};    % last pruning step

    % the archive dropped M.dipfit; restore it from the subject's model file
    [~,stem] = fileparts(full_dcm.name);
    stem     = regexprep(stem,'^bmc_','');
    orig     = load(fullfile(repo,'subject_folder',sprintf('subject_%d',s),[stem '.mat']),'DCM');
    full_dcm.M.dipfit   = orig.DCM.M.dipfit;
    pruned_dcm.M.dipfit = orig.DCM.M.dipfit;

    pE = full_dcm.M.pE;  pC = prior_cov(full_dcm.M.pC);
    rE = pruned_dcm.M.pE; rC = prior_cov(pruned_dcm.M.pC);
    pruned = find(diag(rC) < diag(pC)*0.999);

    % continue the full model
    [Ep,Cp,F_full] = invert(full_dcm, full_dcm.Ep, full_dcm.Eg, Nmax);

    % pruned model, starting from the full-model estimates
    P = spm_vec(full_dcm.Ep); r = spm_vec(rE); P(pruned) = r(pruned);
    [~,~,F_pruned] = invert(pruned_dcm, spm_unvec(P,full_dcm.Ep), full_dcm.Eg, Nmax);

    % BMR of the pruned model from the continued full fit
    dF_bmr = spm_log_evidence(Ep,Cp,pE,pC,rE,rC);

    vEp    = full(spm_vec(Ep));
    dF_bmr = full(dF_bmr); F_full = full(F_full); F_pruned = full(F_pruned);
    row = struct('case',caseName,'subject',s, ...
        'F_full_archived',full_dcm.F,'F_pruned_archived',pruned_dcm.F, ...
        'F_full',F_full,'F_pruned',F_pruned, ...
        'dF_refit',F_pruned-F_full,'dF_bmr',dF_bmr, ...
        'bmr_error',dF_bmr-(F_pruned-F_full), ...
        'max_abs_pruned_estimate',max(abs(vEp(pruned))));
    rows = [rows; row]; %#ok<AGROW>

    save(fullfile(outdir,sprintf('posterior_%s_subj%d.mat',caseName,s)), ...
         'Ep','Cp','F_full','pruned');
    fprintf('%s subj %2d: dF refit %+6.1f | dF BMR %+6.1f | |pruned B| %.3f\n', ...
            caseName,s,row.dF_refit,row.dF_bmr,row.max_abs_pruned_estimate);
end

T = struct2table(rows);
writetable(T,fullfile(outdir,sprintf('summary_%s.csv',caseName)));
end

%=========================================================================
function [Ep,Cp,F] = invert(DCM, P, Q, Nmax)
% Variational Laplace on the archived model from the given starting point.
% The archived xY is already scaled by spm_dcm_erp, so spm_nlsi_N is
% called directly.
M      = DCM.M;
M.P    = P;
M.Q    = Q;
M.Nmax = Nmax;
M.x    = spm_dcm_neural_x(M.pE,M);
[Ep,~,Cp,~,~,F] = spm_nlsi_N(M,DCM.xU,DCM.xY);
end

function C = prior_cov(C)
% Prior covariance as a full matrix, whether stored as matrix or struct.
if isstruct(C) || iscell(C), C = diag(spm_vec(C)); else, C = full(C); end
end
