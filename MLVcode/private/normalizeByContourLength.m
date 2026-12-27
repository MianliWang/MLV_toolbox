function normalized = normalizeByContourLength(counts, lengths)
% Scale each row per 10,000 pixels. A contour (or drawing) with no
% measurable length contributes a zero row instead of NaN or Inf.
lengths = lengths(:);
empty = lengths == 0;
lengths(empty) = 1;
normalized = bsxfun(@rdivide, counts, lengths) * 10000;
normalized(empty,:) = 0;
end
