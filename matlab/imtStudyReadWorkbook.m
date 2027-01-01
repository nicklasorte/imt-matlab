function [in, expected] = imtStudyReadWorkbook(file)
%IMTSTUDYREADWORKBOOK Read and check a study workbook.
%
%   [IN, EXPECTED] = imtStudyReadWorkbook(FILE)
%
%   FILE has a Run sheet (name in column A, value in column B) and can have
%   an Expected sheet (quantity, value, tolerance).
%
%   IN is a struct with one field per row of imtStudyInputs. EXPECTED is a
%   table, with no rows when there is no Expected sheet.
%
%   Every problem goes in one error, imtStudy:workbook, with its cell.
%
%   See also: imtStudyInputs, imtStudyMakeWorkbook, imtStudyRun.

    arguments (Input)
        file {mustBeTextScalar, mustBeFile}
    end
    T = imtStudyInputs(); sheets = sheetnames(file); bad = strings(0, 1); in = struct();
    if ~ismember("Run", sheets)
        error('imtStudy:workbook', '%s has no Run sheet.', file);
    end
    c = readcell(file, 'Sheet', 'Run', 'Range', 'A:B');
    c(cellfun(@(x) isa(x, 'missing'), c)) = {''};
    names = strip(string(c(:, 1))); names(1) = "";                      % row 1 is the heading
    excelError = errorCells(file, "Run");

    given = names(names ~= "");
    for n = setdiff(given, T.name).'
        bad(end+1, 1) = sprintf('Run!A%d: "%s" isn''t an input', find(names == n, 1), n); %#ok<AGROW>
    end
    for k = 1:height(T)
        t = T(k, :); row = find(names == t.name);
        if numel(row) > 1
            bad(end+1, 1) = sprintf('%s is on the Run sheet more than once (rows %s)', t.name, strjoin(string(row), ', ')); %#ok<AGROW>
            continue
        elseif isempty(row)
            v = ''; where = "Run (" + t.name + ")";
        else
            v = c{row, 2}; where = "Run!B" + row + " (" + t.name + ")";
        end
        if ismember("B" + row, excelError)
            bad(end+1, 1) = where + ": an Excel error (such as #N/A)"; %#ok<AGROW>
            continue
        end
        [in.(t.name), why] = oneValue(v, t);
        if why ~= "", bad(end+1, 1) = where + ": " + why; end %#ok<AGROW>
    end
    at = @(n) "Run!B" + find(names == n, 1) + " (" + n + "): ";
    if isempty(bad)                                                     % checks that need two values
        try
            imtBandPowerTier(in.power_tier, imtBandName(in.band));
        catch
            bad(end+1, 1) = at("power_tier") + """" + in.power_tier + """ isn't a power tier of band " + in.band;
        end
        for g = {'az_step_deg', 360; 'el_step_deg', 180}.'
            n = g{2} / in.(g{1});
            if abs(n - round(n)) > 1e-9
                bad(end+1, 1) = at(g{1}) + "the step must divide " + g{2} + " degrees"; %#ok<AGROW>
            end
        end
        miss = in.csv_percentiles(~ismembertol(in.csv_percentiles, imtStudyPercentiles(), 1e-9));
        if ~isempty(miss)
            bad(end+1, 1) = at("csv_percentiles") + strjoin(string(miss), ', ') + " isn't a percentile that the run keeps";
        end
    end

    expected = table(strings(0, 1), zeros(0, 1), zeros(0, 1), 'VariableNames', {'quantity', 'value', 'tolerance'});
    if ismember("Expected", sheets)
        e = readcell(file, 'Sheet', 'Expected', 'Range', 'A:C');
        for k = 2:size(e, 1)
            if isa(e{k, 1}, 'missing'), continue, end
            if ~(isnumeric(e{k, 2}) && isfinite(e{k, 2}) && isnumeric(e{k, 3}) && isfinite(e{k, 3}) && e{k, 3} >= 0)
                bad(end+1, 1) = sprintf('Expected row %d: the value and the tolerance must be numbers', k); %#ok<AGROW>
                continue
            end
            expected(end+1, :) = {string(e{k, 1}), e{k, 2}, e{k, 3}}; %#ok<AGROW>
        end
    end
    if ~isempty(bad)
        error('imtStudy:workbook', '%s has %d problem(s):\n  %s', file, numel(bad), strjoin(bad, newline + "  "));
    end
end

function [v, why] = oneValue(v, t)
% The value of one cell, and what is wrong with it ("" for nothing).
    why = "";
    if isempty(v) || (~isnumeric(v) && strip(string(v)) == "")
        v = t.default{1};
        if t.required, why = "blank"; end
        return
    end
    if t.type == "choice"
        v = char(lower(strip(string(v)))); ok = t.choices{1};
        if ~ismember(v, ok), why = """" + v + """ isn't one of: " + strjoin(ok, ', '); end
        return
    end
    txt = string(v);
    if ~isnumeric(v)
        v = str2double(split(strip(regexprep(txt, '[,;\s]+', ' ')))).';
    end
    v = double(v);
    if any(~isfinite(v)) || ~isreal(v)
        why = """" + txt + """ isn't a number";
    elseif t.type == "number" && ~isscalar(v)
        why = "only one number is allowed";
    elseif any(v < t.min | v > t.max)
        why = txt + " is outside " + t.min + " to " + t.max + " " + t.unit;
    elseif t.whole && any(v ~= round(v))
        why = txt + " isn't a whole number";
    end
end

function refs = errorCells(file, sheet)
% Cells with an Excel error. readcell returns them as blanks.
    d = tempname; unzip(file, d); c = onCleanup(@() rmdir(d, 's')); %#ok<NASGU>
    book = fileread(fullfile(d, 'xl', 'workbook.xml')); rels = fileread(fullfile(d, 'xl', '_rels', 'workbook.xml.rels'));
    tag = regexp(book, ['<(?:\w+:)?sheet\s[^>]*name="' char(sheet) '"[^>]*>'], 'match', 'once');
    id  = regexp(tag, 'r:id="([^"]*)"', 'tokens', 'once');
    rel = regexp(rels, ['<Relationship\s[^>]*Id="' id{1} '"[^>]*>'], 'match', 'once');
    target = regexp(rel, 'Target="/?(?:xl/)?([^"]*)"', 'tokens', 'once');
    x = fileread(fullfile(d, 'xl', target{1}));
    tags = string(regexp(x, '<(?:\w+:)?c\s[^>]*t="e"[^>]*>', 'match'));
    refs = strings(0, 1);
    if ~isempty(tags), refs = string(regexp(strjoin(tags), 'r="([A-Z]+\d+)"', 'tokens')); end
end
