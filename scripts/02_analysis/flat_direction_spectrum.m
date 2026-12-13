function flat_direction_spectrum(post_dir)
%=========================================================================
% Spectrum of the prior-scaled likelihood precision and the composition of
% its flattest direction, from the full-model posteriors saved by
% refit_from_full_estimates.m.
%
%   flat_direction_spectrum()
%   flat_direction_spectrum(post_dir)
%
% For each subject: Lambda = Sigma^1/2 (C^-1 - Pi) Sigma^1/2 on the
% estimated parameters, its eigenvalues, and the loadings of the
% eigenvector with the smallest eigenvalue on H(4), G(:,2) and the pruned
% B parameters. Writes flat_direction.mat (input to plot_flat_direction.m)
% and flat_direction.csv to post_dir.
%=========================================================================

%--------------------------- defaults & checks ---------------------------%
repo = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if nargin < 1 || isempty(post_dir)
    post_dir = fullfile(repo,'results','refit_from_full');
end
spm('defaults','eeg');

%---------------------------- housekeeping --------------------------------%
out  = struct();
rows = [];

for c = {'bmc','bmr'}
    caseName = c{1};
    S     = load(fullfile(repo,'results', ...
            sprintf('DCMs_multi_subject_final_fine_pruning_%s_fail.mat',caseName)),'DCMs_multi');
    files = dir(fullfile(post_dir,sprintf('posterior_%s_subj*.mat',caseName)));
    subj  = sort(cellfun(@(f) sscanf(f,[ 'posterior_' caseName '_subj%d.mat']),{files.name}));

    %------------------------- subject loop -------------------------------%
    for k = 1:numel(subj)
        s  = subj(k);
        D  = load(fullfile(post_dir,sprintf('posterior_%s_subj%d.mat',caseName,s)),'Cp','pruned');
        pE = S.DCMs_multi{s,1}.M.pE;
        pC = diag(spm_vec(S.DCMs_multi{s,1}.M.pC));

        [ev,V] = scaled_spectrum(pC, full(D.Cp));

        % parameter indices of H(4) and G(:,2)
        idx = spm_unvec(1:numel(spm_vec(pE)), pE);
        iG2 = full(idx.G(:,2));
        iH4 = full(idx.H(4));

        v = V(:,1)/norm(V(:,1));
        if v(iH4) < 0, v = -v; end

        out.(caseName).subject(k)       = s;
        out.(caseName).spectrum{k}      = ev;
        out.(caseName).loadH4(k)        = v(iH4);
        out.(caseName).loadG2(k,:)      = v(iG2)';
        out.(caseName).loadPruned(k,:)  = v(D.pruned)';

        rows = [rows; struct('case',caseName,'subject',s, ...
            'smallest_eigenvalue',ev(1),'loading_H4',v(iH4), ...
            'mean_loading_G2',mean(v(iG2)), ...
            'weight_on_pruned_B',sum(v(D.pruned).^2))]; %#ok<AGROW>
    end
end

save(fullfile(post_dir,'flat_direction.mat'),'-struct','out');
writetable(struct2table(rows),fullfile(post_dir,'flat_direction.csv'));
disp(struct2table(rows));
end

%=========================================================================
function [ev,V] = scaled_spectrum(pC, Cp)
% Eigen-decomposition of Sigma^1/2 (C^-1 - Pi) Sigma^1/2 on the subspace of
% estimated parameters (same support rule as spm_nlsi_N). Eigenvalues are
% ascending; columns of V are the eigenvectors in parameter space.
U  = spm_svd(pC,0);
P  = full(U'*pC*U);
Q  = full(U'*Cp*U);
L  = chol((P+P')/2,'lower');
H  = inv((Q+Q')/2) - inv((P+P')/2);
A  = L'*H*L;
[W,E]   = eig((A+A')/2,'vector');
[ev,ix] = sort(E);
V  = U*L*W(:,ix);
end
