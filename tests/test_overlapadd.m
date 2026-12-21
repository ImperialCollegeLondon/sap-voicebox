function tests=test_overlapadd
tests=functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.originalPath=path;
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))),'voicebox'));
end

function teardownOnce(tc)
path(tc.TestData.originalPath);
end

function testRectangularStreaming(tc)
frames=reshape(sin(1:544),17,32);
for inc=[8 16 32]
    for window={inc,ones(32,1)}
        actual=stream_frames(frames,window{1},inc);
        expected=reference_overlapadd(frames,ones(1,32),inc);
        args=inc_if_needed(window{1},inc);
        tc.verifyEqual(actual,expected,'AbsTol',1e-12);
        tc.verifyEqual(actual,v_overlapadd(frames,window{1},args{:}),'AbsTol',1e-12);
    end
end
end

function testWindowedStreaming(tc)
frames=reshape(cos(1:544),17,32);
window=0.5-0.5*cos(2*pi*(0:31)/32);
actual=stream_frames(frames,window,8);
tc.verifyEqual(actual,reference_overlapadd(frames,window,8),'AbsTol',1e-12);
tc.verifyEqual(actual,v_overlapadd(frames,window,8),'AbsTol',1e-12);
end

function testComplexStreaming(tc)
frames=reshape(exp(1i*(1:544)/7),17,32);
actual=stream_frames(frames,8,8);
tc.verifyEqual(actual,reference_overlapadd(frames,ones(1,32),8),'AbsTol',1e-12);
end

function testMismatchedSavedWindow(tc)
frames=ones(2,32);
[~,state]=v_overlapadd(frames(1,:),ones(1,32),8);
state.w=ones(1,31);
caught=false;
try
    v_overlapadd(frames(2,:),state);
catch exception
    caught=true;
    tc.verifyEqual(exception.message,'window length does not match frames size');
end
tc.verifyTrue(caught,'A mismatched saved window must be rejected.');
end

function x=stream_frames(frames,window,inc)
args=inc_if_needed(window,inc);
[x,state]=v_overlapadd(frames(1:2,:),window,args{:});
for limits={[3 3],[4 9],[10 17]}
    span=limits{1};
    [next,state]=v_overlapadd(frames(span(1):span(2),:),state);
    x=[x;next];
end
x=[x;state.xx];
end

function args=inc_if_needed(window,inc)
if isscalar(window)
    args={};
else
    args={inc};
end
end

function x=reference_overlapadd(frames,window,inc)
[nr,nf]=size(frames);
x=zeros(nf+(nr-1)*inc,1);
for row=1:nr
    indices=(row-1)*inc+(1:nf);
    x(indices)=x(indices)+(frames(row,:).*window).';
end
end
