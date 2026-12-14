function test_musort()
%TEST_MUSORT Tests of usort in MATLAB and GNU Octave (struct input; table
%   input in MATLAB). Run from the folder musort/tests.
    addpath(fullfile(fileparts(mfilename('fullpath')), '..'));
    n = 0;
    % numbers
    S.x = [-5; -10; 3; -0.5; NaN; 100; 1e20; -100.25; 2; 9e19];
    R = usort(S, 'x');
    n = n + ok_(isequaln(R.x, [-100.25; -10; -5; -0.5; 2; 3; 100; 9e19; ...
                              1e20; NaN]));
    R = usort(S, '-x');
    n = n + ok_(isequaln(R.x(1:3), [NaN; 1e20; 9e19]));
    R = usort(S, 'x', 'MFirst', true);
    n = n + ok_(isnan(R.x(1)));
    R = usort(S, '-x', 'MFirst', true);
    n = n + ok_(isnan(R.x(end)));
    % stable, several keys
    D.g = mod((0:299)', 3); D.id = (0:299)';
    R = usort(D, 'g');
    n = n + ok_(all(diff(R.id(R.g == 1)) > 0));
    R = usort(D, '-g');
    n = n + ok_(R.g(1) == 2 && all(diff(R.id(R.g == 2)) > 0));
    E.a = [1; 1; 2; 2]; E.b = [1; 2; 1; 2];
    [~, p] = usort(E, '-a b');
    n = n + ok_(isequal(p, [3; 4; 1; 2]));
    [~, p] = usort(E, {'a', '-b'});
    n = n + ok_(isequal(p, [2; 1; 4; 3]));
    % text
    W.s = {'Zebra'; 'Hrad'; 'Chata'; 'Cesta'; 'apple'; ''};
    R = usort(W, 's');
    n = n + ok_(isequal(R.s, {'apple'; 'Cesta'; 'Chata'; 'Hrad'; ...
                              'Zebra'; ''}));
    R = usort(W, '-s');
    n = n + ok_(isequal(R.s(1:2), {''; 'Zebra'}));
    U.s = {'b'; 'a'; 'C'};
    R = usort(U, 's', 'Collate', @(c) c);
    n = n + ok_(isequal(R.s, {'C'; 'a'; 'b'}));
    if usejava('jvm')
        V.s = {'čaj'; 'Cesta'; 'Hrad'; 'Chata'};
        R = usort(V, 's', 'Locale', 'cs_CZ');
        n = n + ok_(isequal(R.s, {'Cesta'; 'čaj'; 'Hrad'; 'Chata'}));
        V.s = {'b'; 'a'; 'Á'; 'A'};
        R = usort(V, 's', 'Locale', 'en_US', 'Strength', 1);
        n = n + ok_(isequal(R.s, {'a'; 'Á'; 'A'; 'b'}));
        V.s = {'🍐'; '🍎'; '🍐'};
        R = usort(V, 's', 'Locale', 'en_US');
        n = n + ok_(isequal(R.s, {'🍎'; '🍐'; '🍐'}));
    end
    % words
    M.make = {'VW Rabbit'; 'Audi 5000'; 'AMC Pacer'; 'VW Dasher'; ...
              'Lincoln Mark'; 'Buick Opel'; 'Mercury Zephyr'; ''};
    R = usort(M, 'make', 'First', 'VW, pos');
    n = n + ok_(isequal(R.make(1:2), {'VW Dasher'; 'VW Rabbit'}) && ...
                isempty(R.make{end}));
    R = usort(M, 'make', 'Last', {'Audi 5000', 'AMC Pacer'});
    n = n + ok_(isequal(R.make(6:8), {'AMC Pacer'; 'Audi 5000'; ''}));
    R = usort(M, 'make', 'First', '^(merc|linc), regex', 'IgnoreCase', true);
    n = n + ok_(isequal(R.make(1:2), {'Lincoln Mark'; 'Mercury Zephyr'}));
    R = usort(M, '-make', 'First', 'VW, pos');
    n = n + ok_(isempty(R.make{1}) && ...
                isequal(R.make(7:8), {'VW Rabbit'; 'VW Dasher'}));
    X.x = [1; 2; 3; NaN; 4];
    R = usort(X, 'x', 'First', 3, 'Last', 1);
    n = n + ok_(isequaln(R.x, [3; 2; 4; 1; NaN]));
    n = n + ok_(throws_(@() usort(X, 'x', 'First', '(, regex')));
    % subset and by
    Y.x = [5; 4; 3; 2; 1; 0];
    R = usort(Y, 'x', 'Subset', ismember(Y.x, [5 3 1]));
    n = n + ok_(isequal(R.x, [1; 4; 3; 2; 5; 0]));
    R = usort(Y, 'x', 'Subset', 1:3);
    n = n + ok_(isequal(R.x, [3; 4; 5; 2; 1; 0]));
    G.g = [2; 1; 2; 1]; G.x = [1; 2; 3; 4];
    R = usort(G, '-x', 'By', 'g');
    n = n + ok_(isequal([R.g, R.x], [1 4; 1 2; 2 3; 2 1]));
    R = usort(G, 'g x', 'By', 'g');
    n = n + ok_(isequal(R.x, [2; 4; 1; 3]));
    % errors and edge cases
    Z.x = [2; 1];
    n = n + ok_(throws_(@() usort(Z, 'x', 'MFirst', true, 'MLast', true)));
    n = n + ok_(throws_(@() usort(Z, 'x', 'First', 'a', ...
                                  'FirstMode', 'fuzzy')));
    n = n + ok_(throws_(@() usort(Z, '- x')));
    n = n + ok_(throws_(@() usort(Z, 'nosuch')));
    n = n + ok_(throws_(@() usort(Z, 'x', 'NoSuch', 1)));
    F.f1 = [2; 1; 1]; F.f2 = [0; 1; 0];
    [~, p] = usort(F, 'f*');
    n = n + ok_(isequal(p, [3; 2; 1]));
    if exist('table', 'class') || exist('table') == 2         %#ok<EXIST>
        T = table({'b'; 'a'; ''}, [1; 2; 3], 'VariableNames', {'s', 'v'});
        R = usort(T, 's');
        n = n + ok_(isequal(R.v, [2; 1; 3]));
        T.c = categorical({'two'; 'one'; 'three'}, {'one', 'two', 'three'});
        R = usort(T, 'c', 'First', 'three');
        n = n + ok_(isequal(R.v, [3; 2; 1]));
        T.t = string({'b'; missing; 'a'});
        R = usort(T, 't');
        n = n + ok_(isequal(R.v, [3; 1; 2]));
    end
    fprintf('musort: %d tests passed\n', n);
end

function r = ok_(c)
    if ~c
        st = dbstack;
        error('test_musort:fail', 'test failed at line %d', st(2).line);
    end
    r = 1;
end

function r = throws_(f)
    r = false;
    try
        f();
    catch err
        r = strcmp(err.identifier, 'usort:invalid');
    end
end
