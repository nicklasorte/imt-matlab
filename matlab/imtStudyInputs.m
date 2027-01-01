function T = imtStudyInputs()
%IMTSTUDYINPUTS Every input of the study workbook, one row per input.
%
%   T = imtStudyInputs() returns a table with these columns:
%       name      input name, in column A of the Run sheet
%       type      "number", "list" (numbers with spaces), or "choice"
%       required  true: a blank cell is an error
%       default   value of a blank cell ([] for none)
%       min, max  limits of a number, or of each number in a list
%       whole     true: a whole number
%       choices   the words that a choice accepts
%       unit, help
%
%   The reader, the workbook maker, and the README sheet all use this table.
%   A value that sets the study has no default.
%
%   See also: imtStudyReadWorkbook, imtStudyMakeWorkbook, imtStudyRun.

    none = strings(1, 0);
    c = {
        'band',            'choice', true,  [],            NaN, NaN,   false, ["2.7ghz" "4.4-4.94ghz"], '', ...
            '2.7ghz is 2700-2800 MHz. 4.4-4.94ghz is 4400-4940 MHz'
        'power_tier',      'choice', true,  [],            NaN, NaN,   false, ["rural" "nonrural" "itu10mhz" "itu20mhz" "baseline" "plus3db"], '', ...
            ['Sector peak EIRP. 2.7ghz: rural is 65 dBm/MHz, nonrural is 62.15, itu10mhz is 62.28, itu20mhz is 59.27. ' ...
            '4.4-4.94ghz: baseline is 65 dBm/MHz, plus3db is 68']
        'environment',     'choice', true,  [],            NaN, NaN,   false, ["urban" "suburban"], '', ...
            'urban: 20 m base station, 400 m cell. suburban: 25 m base station, 800 m cell'
        'num_draws',       'number', true,  [],            1,   1e6,   true,  none, '', 'Monte Carlo draws (snapshots)'
        'seed',            'number', true,  [],            0,   2^32-1, true, none, '', 'Random number seed. The same seed repeats the run'
        'ues_per_sector',  'number', true,  [],            1,   100,   true,  none, '', 'UEs served at once in the sector. Each gets one beam and an equal part of the power'
        'output_frame',    'choice', true,  [],            NaN, NaN,   false, ["panel" "global"], '', ...
            'Elevation 0 in the results. panel: the panel boresight, 6 degrees below the horizon. global: the horizon'
        'az_step_deg',     'number', false, 2,             0.5, 30,    false, none, 'deg', 'Azimuth step of the grid, -180 to 180'
        'el_step_deg',     'number', false, 1,             0.5, 30,    false, none, 'deg', 'Elevation step of the grid, -90 to 90'
        'bin_width_db',    'number', false, 0.1,           0.05, 1,    false, none, 'dB', 'Width of the histogram bins, from -100 to 120 dBm'
        'narrowband_mhz',  'number', false, [],            0.001, 100, false, none, 'MHz', ...
            'Also calculate the EIRP density that a receiver this narrow sees. Blank for no'
        'csv_percentiles', 'list',   false, [5 50 95 99],  0.1, 99.9,  false, none, '%', ...
            'Percentiles in the CSV file: whole numbers 1 to 99, and 0.1 to 0.9 and 99.1 to 99.9 in steps of 0.1'
        };
    T = cell2table(c, 'VariableNames', {'name', 'type', 'required', 'default', 'min', 'max', 'whole', 'choices', 'unit', 'help'});
    for k = ["name" "type" "unit" "help"], T.(k) = string(T.(k)); end
end
