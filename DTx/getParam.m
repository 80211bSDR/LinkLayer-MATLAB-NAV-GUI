function v = getParam(name,default)
% GETPARAM: Returns the value chosen for the next run, or the default value
% Function Arguments:
% name:    Name of the parameter
% default: Value to use when the parameter was not chosen
% v:       Value to use in the next run

% userParams: Struct of chosen values, filled in by GUIMain or a test suite.
%      The init script empties it, so the values apply to one run only.
global userParams

if isstruct(userParams) && isfield(userParams,name)
    v = userParams.(name);
else
    v = default;
end
end % END FUNCTION GETPARAM
