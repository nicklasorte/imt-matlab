function id = thrownId(f)
%THROWNID Error identifier that F raises, or '' when it runs. For tests.
    id = '';
    try
        f();
    catch err
        id = err.identifier;
        if isempty(id), id = 'noIdentifier'; end
    end
end
