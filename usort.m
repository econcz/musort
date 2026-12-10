function [T, p] = usort(T, keys, varargin)
%USORT Stable sort of a table or struct like Stata's usort 2.0.0.
%   [T, p] = USORT(T, KEYS) sorts the rows of T, a table (MATLAB) or a
%   scalar struct of column vectors (MATLAB and GNU Octave), and returns
%   the sorted data and the row positions P (T_sorted = T(P,:)).
%
%   KEYS are variable names, each with an optional attached + (ascending,
%   default) or - (descending): one text such as "-mpg price" or a cell
%   array/string array of names; * and ? wildcards are expanded;
%   duplicates and By variables are skipped.
%
%   Rules shared by all ports (Stata, Python, R, Julia, MATLAB/Octave):
%   the sort is stable; numbers are compared as numbers and text by the
%   collation rules of a locale (java.text.Collator when Java is
%   available, otherwise code points with ASCII case ignored first);
%   missing values (NaN, '', "", <missing>, <undefined>, NaT) come last,
%   or first with MFirst; IgnoreM sorts them as ordinary values (text
%   first, numbers last); First and Last list words whose rows come first
%   (in the order of the words) or last (the first word very last); a
%   descending key reverses the whole order of that key, missing values
%   and words included; Subset sorts only the selected rows among their
%   own positions; By sorts within groups.
%
%   Name-value options:
%     'By'         group variables, sorted ascending before the keys
%     'Subset'     logical vector or row positions to sort (others stay)
%     'First'      words whose rows come first; a text may end in
%                  ", pos", ", rpos" or ", regex" as in Stata
%     'Last'       words whose rows come last
%     'FirstMode', 'LastMode'   'exact' (default), 'pos', 'rpos', 'regex'
%     'IgnoreCase' match the words regardless of case (false)
%     'MFirst', 'MLast', 'IgnoreM'   placement of missing values
%     'Locale'     e.g. 'cs_CZ' (Java collator; default 'en_US')
%     'Strength'   collator strength 1 to 4 (Java)
%     'Format'     sprintf format of numbers matched as text ('%.15g')
%     'Collate'    function handle: cell array of text -> sort keys
%                  (numeric vector or cell array of text)
%
%   Example:
%     S.make = {'VW Golf'; 'Audi'; 'AMC'; ''; 'VW Polo'};
%     S.mpg  = [30; 25; 18; 22; 30];
%     R = usort(S, '-mpg make');
%     R = usort(S, 'make', 'First', 'VW, pos');
%     R = usort(S, 'make', 'Subset', 1:3);

    o = parse_options_(varargin);
    if o.mfirst && o.mlast
        error('usort:invalid', 'MFirst and MLast may not be combined');
    end
    [cols, n] = columns_(T);
    by = cellstr_(o.by);
    for i = 1:numel(by)
        if ~any(strcmp(cols, by{i}))
            error('usort:invalid', 'variable %s not found', by{i});
        end
    end
    try
        sprintf(o.format, 1.5);
    catch
        error('usort:invalid', 'invalid format ''%s''', o.format);
    end
    [names, desc] = keys_(keys, cols, by);
    [fw, fm] = words_(o.first, o.firstmode, 'First', o.format);
    [lw, lm] = words_(o.last, o.lastmode, 'Last', o.format);
    if isempty(o.subset)
        idx = (1:n)';
    elseif islogical(o.subset)
        if numel(o.subset) ~= n
            error('usort:invalid', 'Subset must have one value per row');
        end
        idx = find(o.subset(:));
    else
        idx = unique(round(o.subset(:)));
        idx = idx(idx >= 1 & idx <= n);
    end
    p = (1:n)';
    if numel(idx) >= 2
        m = numel(idx);
        vars = [by(:); names(:)];
        dsc = [false(numel(by), 1); desc(:)];
        K = zeros(m, 3 * numel(vars) + 1);
        for i = 1:numel(vars)
            [k, miss, text, nums, isstr] = column_(getcol_(T, vars{i}), ...
                                                   idx, o);
            c = 4 * ones(m, 1);
            if o.mfirst && ~o.ignorem
                c(miss) = 0;
            elseif o.ignorem
                c(miss) = 5 - 2 * isstr;
            else
                c(miss) = 8;
            end
            r = zeros(m, 1);
            if i > numel(by) && (~isempty(fw) || ~isempty(lw))
                m1 = match_(text, nums, fw, fm, o.ignorecase);
                m2 = match_(text, nums, lw, lm, o.ignorecase);
                m2(m1 > 0) = 0;
                c(m1 > 0) = 2;
                r(m1 > 0) = m1(m1 > 0);
                c(m2 > 0) = 6;
                r(m2 > 0) = numel(lw) - m2(m2 > 0) + 1;
            end
            if dsc(i)
                c = -c; r = -r; k = -k;
            end
            K(:, 3 * i - 2 : 3 * i) = [c, r, k];
        end
        K(:, end) = (1:m)';
        [~, ord] = sortrows(K);
        p(idx) = idx(ord);
    end
    if isstruct(T)
        f = fieldnames(T);
        for i = 1:numel(f)
            v = T.(f{i});
            T.(f{i}) = v(p, :);
        end
    else
        T = T(p, :);
    end
end

function o = parse_options_(args)
    o = struct('by', {{}}, 'subset', [], 'first', [], 'last', [], ...
               'firstmode', 'exact', 'lastmode', 'exact', ...
               'ignorecase', false, 'mfirst', false, 'mlast', false, ...
               'ignorem', false, 'locale', '', 'strength', [], ...
               'format', '%.15g', 'collate', []);
    if mod(numel(args), 2)
        error('usort:invalid', 'options must be name-value pairs');
    end
    for i = 1:2:numel(args)
        name = lower(char(args{i}));
        if ~isfield(o, name)
            error('usort:invalid', 'unknown option %s', char(args{i}));
        end
        v = args{i + 1};
        if isa(v, 'string') && isscalar(v)
            v = char(v);
        end
        o.(name) = v;
    end
    o.ignorecase = logical(o.ignorecase); o.mfirst = logical(o.mfirst);
    o.mlast = logical(o.mlast); o.ignorem = logical(o.ignorem);
    if ~isempty(o.strength) && ~any(o.strength == 1:4)
        error('usort:invalid', 'Strength must be 1 to 4');
    end
end

function c = cellstr_(x)
    if isempty(x)
        c = {};
    elseif ischar(x)
        c = {x};
    elseif isa(x, 'string')
        c = cellstr(x(:));
    else
        c = x(:)';
    end
end

function [cols, n] = columns_(T)
    if isstruct(T)
        cols = fieldnames(T)';
        if isempty(cols)
            n = 0;
        else
            n = size(T.(cols{1}), 1);
        end
    elseif isa(T, 'table')
        cols = T.Properties.VariableNames;
        n = height(T);
    else
        error('usort:invalid', 'T must be a table or a scalar struct');
    end
end

function v = getcol_(T, name)
    v = T.(name);
end

function [names, desc] = keys_(keys, cols, by)
    if ischar(keys) || (isa(keys, 'string') && isscalar(keys))
        tokens = regexp(strtrim(char(keys)), '\s+', 'split');
    else
        tokens = cellstr_(keys);
    end
    names = {}; desc = false(0, 1); seen = by;
    for i = 1:numel(tokens)
        tok = strtrim(char(tokens{i}));
        sgn = '';                     % Octave drops empty tokens
        if ~isempty(tok) && any(tok(1) == '+-')
            sgn = tok(1);
            tok = tok(2:end);
        end
        t = {sgn, tok};
        if isempty(tok) || any(tok(1) == '+-') || any(isspace(tok(1)))
            error('usort:invalid', ...
                  'a sign must be attached to a name: ''%s''', [sgn, tok]);
        end
        name = t{2};
        if any(ismember('*?', name))
            rx = ['^', regexptranslate('wildcard', name), '$'];
            hit = cols(~cellfun(@isempty, regexp(cols, rx, 'once')));
        else
            hit = cols(strcmp(cols, name));
        end
        if isempty(hit)
            error('usort:invalid', 'variable %s not found', name);
        end
        for j = 1:numel(hit)
            if ~any(strcmp(seen, hit{j}))
                seen{end + 1} = hit{j};             %#ok<AGROW>
                names{end + 1} = hit{j};            %#ok<AGROW>
                desc(end + 1, 1) = strcmp(t{1}, '-'); %#ok<AGROW>
            end
        end
    end
end

function [words, mode] = words_(spec, mode, option, fmt)
    words = {};
    if isempty(spec)
        mode = 'exact';
        return
    end
    if isnumeric(spec)
        words = arrayfun(@(x) sprintf(fmt, x), spec(:)', ...
                         'UniformOutput', false);
    elseif ischar(spec)
        t = regexp(spec, '^(.*?),\s*([A-Za-z]+)\s*$', 'tokens', 'once');
        if ~isempty(t) && ~isempty(mode_(t{2}))
            spec = t{1};
            mode = t{2};
        end
        words = regexp(spec, '"[^"]*"|\S+', 'match');
        for i = 1:numel(words)
            if numel(words{i}) > 1 && words{i}(1) == '"'
                words{i} = words{i}(2:end - 1);
            end
        end
    else
        words = cellstr_(spec);
    end
    mode = mode_(mode);
    if isempty(mode)
        error('usort:invalid', '%s: mode must be exact, pos, rpos or regex', ...
              option);
    end
    if strcmp(mode, 'regex')
        for i = 1:numel(words)
            try                       % MATLAB regexp does not complain
                if usejava('jvm')
                    java.util.regex.Pattern.compile(words{i});
                else
                    regexp('x', words{i}, 'once');
                end
            catch
                error('usort:invalid', ...
                      '%s: invalid regular expression ''%s''', option, ...
                      words{i});
            end
        end
    end
end

function m = mode_(x)
    a = {'exact', 'pos', 'rpos', 'regex', 'strpos', 'ustrpos', 'strrpos', ...
         'ustrrpos', 'regexm', 'ustrregexm'};
    b = {'exact', 'pos', 'rpos', 'regex', 'pos', 'pos', 'rpos', 'rpos', ...
         'regex', 'regex'};
    m = b(strcmpi(a, char(x)));
    if isempty(m)
        m = '';
    else
        m = m{1};
    end
end

function [k, miss, text, nums, isstr] = column_(x, idx, o)
    x = x(idx, :);
    m = numel(idx);
    nums = [];
    isstr = false;
    if isnumeric(x) || islogical(x)
        nums = double(x(:, 1));
        miss = isnan(nums);
        k = nums;
        k(miss) = 0;
        text = cell(m, 1);
        text(~miss) = arrayfun(@(v) sprintf(o.format, v), nums(~miss), ...
                               'UniformOutput', false);
        return
    end
    if isa(x, 'categorical')
        miss = isundefined(x);
        k = double(x);
        k(miss) = 0;
        text = cellstr(x);
        text(miss) = {[]};
        return
    end
    if iscellstr(x) || isa(x, 'string') || ischar(x)
        if isa(x, 'string')
            miss = ismissing(x) | x == "";
            x(ismissing(x)) = "";
            text = cellstr(x);
        elseif ischar(x)
            text = cellstr(x);
            miss = cellfun(@isempty, text);
        else
            text = x(:);
            miss = cellfun(@isempty, text);
        end
        text(miss) = {[]};
        k = zeros(m, 1);
        k(~miss) = rank_(text(~miss), o);
        isstr = true;
        return
    end
    miss = ismissing(x);                     % datetime, duration, others
    [~, ~, k] = unique(x);
    k = double(k);
    k(miss) = 0;
    text = cellstr(string(x));
    text(miss) = {[]};
end

function r = rank_(s, o)
    [u, ~, j] = unique(s);
    if ~isempty(o.collate)
        key = o.collate(u);
        if iscell(key)
            [~, ~, ru] = unique(key);
        else
            [~, ~, ru] = unique(key(:));
        end
    elseif usejava('jvm')
        loc = o.locale;
        if isempty(loc)
            loc = 'en_US';
        end
        col = java.text.Collator.getInstance( ...
            java.util.Locale.forLanguageTag(strrep(loc, '_', '-')));
        if ~isempty(o.strength)
            col.setStrength(o.strength - 1);       % PRIMARY = 0
        end
        col.setDecomposition(java.text.Collator.CANONICAL_DECOMPOSITION);
        a = javaArray('java.lang.String', numel(u));
        for i = 1:numel(u)
            a(i) = java.lang.String(u{i});
        end
        java.util.Arrays.sort(a, col);
        sorted = cell(numel(u), 1);
        q = zeros(numel(u), 1);
        for i = 1:numel(u)
            sorted{i} = char(a(i));
            q(i) = (i == 1 || col.compare(a(i - 1), a(i)) ~= 0);
        end
        [~, pos] = ismember(u, sorted);
        q = cumsum(q);
        ru = q(pos);
    else
        if ~isempty(o.locale) || ~isempty(o.strength)
            error('usort:invalid', ...
                  'Locale and Strength need Java, or pass Collate');
        end
        [~, ~, a] = unique(lower(u));
        [~, ~, b] = unique(u);
        [~, ~, ru] = unique([a(:), b(:)], 'rows');
    end
    r = double(ru(j));
end

function out = match_(text, nums, words, mode, ic)
    m = numel(text);
    out = zeros(m, 1);
    if isempty(words)
        return
    end
    ok = ~cellfun(@isempty, text);
    low = text;
    if ic
        low(ok) = lower(text(ok));
    end
    for j = 1:numel(words)
        w = words{j};
        lw = w;
        if ic
            lw = lower(w);
        end
        hit = false(m, 1);
        switch mode
            case 'exact'
                hit(ok) = strcmp(low(ok), lw);
                v = str2double(w);
                if ~isempty(nums) && ~isnan(v)
                    hit = hit | nums == v;
                end
            case 'regex'
                if ic
                    hit(ok) = ~cellfun(@isempty, ...
                        regexp(text(ok), w, 'once', 'ignorecase'));
                else
                    hit(ok) = ~cellfun(@isempty, regexp(text(ok), w, 'once'));
                end
            otherwise
                hit(ok) = ~cellfun(@isempty, strfind(low(ok), lw));
        end
        out(out == 0 & hit) = j;
    end
end
