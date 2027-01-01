function file = imtStudyMakeWorkbook(file, values, expected)
%IMTSTUDYMAKEWORKBOOK Write a study workbook.
%
%   FILE = imtStudyMakeWorkbook(FILE)
%   FILE = imtStudyMakeWorkbook(FILE, VALUES)
%   FILE = imtStudyMakeWorkbook(FILE, VALUES, EXPECTED)
%
%   VALUES is a struct with values for the Run sheet (see imtStudyInputs). An
%   input that isn't in VALUES gets its default, or a blank cell. EXPECTED is
%   a table with the columns quantity, value, and tolerance.
%
%   An existing file is never replaced (imtStudy:fileExists).
%
%   See also: imtStudyInputs, imtStudyReadWorkbook.

    arguments (Input)
        file {mustBeTextScalar}
        values (1,1) struct = struct()
        expected = []
    end
    if isfile(file)
        error('imtStudy:fileExists', '%s exists. Choose another name.', file);
    end
    T = imtStudyInputs();
    imtAasCheckOptionNames(values, cellstr(T.name), 'imtStudyMakeWorkbook');

    run_ = [{'name', 'value', 'unit', 'what it is'}; repmat({''}, height(T), 4)];
    help_ = [{'name', 'what it is', 'unit', 'allowed', 'if blank'}; repmat({''}, height(T), 5)];
    for k = 1:height(T)
        t = T(k, :); v = t.default{1};
        if isfield(values, t.name), v = values.(t.name); end
        if numel(v) > 1 && isnumeric(v), v = char(strjoin(string(v), ' ')); end
        if isempty(v), v = ''; end
        run_(k+1, :) = {char(t.name), v, char(t.unit), char(t.help)};
        allowed = sprintf('%.10g to %.10g', t.min, t.max);
        if t.type == "choice", allowed = char(strjoin(t.choices{1}, ' or ')); end
        blank = 'not allowed';
        if ~t.required && isempty(t.default{1}), blank = 'not calculated'; end
        if ~t.required && ~isempty(t.default{1}), blank = char("uses " + strjoin(string(t.default{1}), ' ')); end
        help_(k+1, :) = {char(t.name), char(t.help), char(t.unit), allowed, blank};
    end
    writecell(run_, file, 'Sheet', 'Run');
    if ~isempty(expected)
        writecell([{'quantity', 'value', 'tolerance'}; cellstr(expected.quantity), num2cell([expected.value expected.tolerance])], ...
            file, 'Sheet', 'Expected');
    end
    top = {'IMT AAS EIRP heatmap inputs. DRAFT//PRE-DECISIONAL'
        'Run: one value per row, in column B. Don''t change the names in column A.'
        'Expected: the results of the study. The script compares your run with them. Delete the sheet if you change an input.'
        ''};
    writecell([[top, repmat({''}, 4, 4)]; help_], file, 'Sheet', 'README');
end
