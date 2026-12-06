#include <vector>

double tmp_mean(const std::vector<double>& v) {
  double tmp = 0.0;
  for (double x : v) tmp += x;
  return tmp / v.size();
}
